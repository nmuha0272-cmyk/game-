using System.Collections.Generic;
using UnityEngine;

// Builds Chapter 1 when the game starts: the level model (all the walls,
// rooms and props, exported from Godot), colliders, lights, signs, the moon,
// fog and ambient light. (Doors, items, notes and the Long Man are added by
// SZWorld.) Change the level in Godot
// (tools/make_chapter1.py), re-export (tools/export_for_unity.gd), and the
// Unity version matches.
namespace Deepwell
{
    public static class SZLevelBuilder
    {
        // How bright a Godot light is in Unity's built-in renderer (guessed: tune here).
        const float EnergyToIntensity = 1.6f;
        // Only this many lights cast shadows (shadowed point lights are expensive).
        const int MaxShadowLights = 12;

        // For the puzzles: the lights of each puzzle light group, and the parts of
        // each puzzle mover (a gate, a shutter), by puzzle piece number.
        public static readonly Dictionary<int, List<Light>> LightGroups = new Dictionary<int, List<Light>>();
        public static readonly Dictionary<int, List<Transform>> MoverParts = new Dictionary<int, List<Transform>>();
        // Level objects a downloaded asset can replace: "DESK_3" -> its parts.
        static readonly Dictionary<string, List<Transform>> SlotGroups = new Dictionary<string, List<Transform>>();

        // Lamps on a cable (their hooks), and the wheelchair in Ward Zero.
        public static readonly List<Transform> SwingingLamps = new List<Transform>();
        public static readonly List<Transform> ChairParts = new List<Transform>();
        static readonly Dictionary<int, List<Transform>> LampParts = new Dictionary<int, List<Transform>>();
        const float CableLength = 0.55f;

        // The full level (with the hospital pack and the other downloaded models) if this
        // copy of the project has it; otherwise the public one. See tools/export_for_unity.gd.
        public static string Pick(string chapter)
        {
            return Resources.Load<TextAsset>($"Levels/{chapter}_full") != null && Resources.Load<GameObject>($"Levels/{chapter}_full_level") != null
                ? chapter + "_full" : chapter;
        }

        static void AddMoverPart(int mover, Transform part)
        {
            if (mover < 0) return;
            if (!MoverParts.TryGetValue(mover, out var list)) MoverParts[mover] = list = new List<Transform>();
            list.Add(part);
        }

        public static SZLevelData Build(string chapter, Transform parent)
        {
            LightGroups.Clear();
            MoverParts.Clear();
            SlotGroups.Clear();
            SwingingLamps.Clear();
            ChairParts.Clear();
            LampParts.Clear();
            chapter = Pick(chapter);
            var json = Resources.Load<TextAsset>($"Levels/{chapter}");
            if (json == null)
            {
                Debug.LogError($"Levels/{chapter}.json is missing from Assets/Resources. Re-export it from Godot.");
                return null;
            }
            var data = JsonUtility.FromJson<SZLevelData>(json.text);

            BuildGeometry(chapter, parent);
            BuildEnvironment(data, parent);
            BuildLights(data, parent);
            BuildLabels(data, parent);
            BuildColliders(data, parent);
            return data;
        }

        // The level model: anything named "COL_..." is solid.
        // The editor's level preview (Deepwell > Show Level in Scene): the level
        // model with your downloaded assets swapped in, without the game running.
        public static GameObject PreviewGeometry(string chapter, Transform parent)
        {
            MoverParts.Clear();
            SlotGroups.Clear();
            ChairParts.Clear();
            LampParts.Clear();
            return BuildGeometry(Pick(chapter), parent, preview: true);
        }

        static GameObject BuildGeometry(string chapter, Transform parent, bool preview = false)
        {
            var prefab = Resources.Load<GameObject>($"Levels/{chapter}_level");
            if (prefab == null)
            {
                Debug.LogError($"Levels/{chapter}_level.glb didn't import. Is the glTFast package installed? (Window > Package Manager)");
                return null;
            }
            var level = Object.Instantiate(prefab, parent);
            level.name = "LevelGeometry";
            SZGraphics.NotSoShiny(level, 0.12f);  // real metal (pipes, fences) keeps a little shine
            int solid = 0;
            foreach (var filter in level.GetComponentsInChildren<MeshFilter>())
            {
                // A model with several materials (like the ground and rock) is split into
                // child pieces, so check the piece's parents for the "COL_" name too.
                if (!preview && filter.sharedMesh != null && IsSolid(filter.transform, level.transform))
                {
                    var collider = filter.gameObject.AddComponent<MeshCollider>();
                    collider.sharedMesh = filter.sharedMesh;
                    solid++;
                }
            }
            // Parts of puzzle movers are named "...MOVER_<n>_...": they move when that puzzle is solved.
            foreach (Transform t in level.GetComponentsInChildren<Transform>())
            {
                var m = System.Text.RegularExpressions.Regex.Match(t.name, @"MOVER_(\d+)_");
                if (m.Success && (t.parent == null || !System.Text.RegularExpressions.Regex.IsMatch(t.parent.name, @"MOVER_\d+_")))
                    AddMoverPart(int.Parse(m.Groups[1].Value), t);
                if (t.name.StartsWith("CHAIR_") && !t.parent.name.StartsWith("CHAIR_")) ChairParts.Add(t);
                var lamp = System.Text.RegularExpressions.Regex.Match(t.name, @"^LAMP_(\d+)_");
                if (lamp.Success && !t.parent.name.StartsWith("LAMP_"))
                {
                    int number = int.Parse(lamp.Groups[1].Value);
                    if (!LampParts.TryGetValue(number, out var bits)) LampParts[number] = bits = new List<Transform>();
                    bits.Add(t);
                }
                var slot = System.Text.RegularExpressions.Regex.Match(t.name, @"SLOT_([A-Z]+_\d+)_");
                if (slot.Success && (t.parent == null || !t.parent.name.Contains("SLOT_")))
                {
                    if (!SlotGroups.TryGetValue(slot.Groups[1].Value, out var list)) SlotGroups[slot.Groups[1].Value] = list = new List<Transform>();
                    list.Add(t);
                }
            }
            ReplaceWithAssets(parent);
            if (solid == 0 && !preview) Debug.LogError("Deepwell: no solid level parts were found, so you would fall through the floor.");
            return level;
        }

        static bool IsSolid(Transform t, Transform root)
        {
            for (; t != null && t != root; t = t.parent)
                if (t.name.StartsWith("COL_")) return true;
            return false;
        }

        // Desks, computers and the team's car: if a downloaded asset is in that
        // slot (Deepwell > Asset Slots), it stands in their place. Their colliders
        // stay, so you still bump into them the same way.
        class Spot { public Bounds bounds; public Quaternion facing; }

        static void ReplaceWithAssets(Transform parent)
        {
            // Pieces of the same kind that touch (a monitor and its screen, the
            // drops round a blood splat) become one spot, and one asset fills it.
            var spots = new Dictionary<string, List<Spot>>();
            foreach (var pair in SlotGroups)
            {
                var id = pair.Key.Substring(0, pair.Key.LastIndexOf('_')).ToLowerInvariant();
                if (!SZAssets.CanReplace(id)) continue;
                var renderers = new List<Renderer>();
                foreach (var t in pair.Value) renderers.AddRange(t.GetComponentsInChildren<Renderer>());
                if (renderers.Count == 0) continue;
                var bounds = renderers[0].bounds;
                foreach (var r in renderers) bounds.Encapsulate(r.bounds);
                foreach (var r in renderers) r.enabled = false;
                if (!spots.TryGetValue(id, out var list)) spots[id] = list = new List<Spot>();
                var grown = bounds;
                grown.Expand(0.2f);
                var near = list.Find(sp => sp.bounds.Intersects(grown));
                if (near != null) near.bounds.Encapsulate(bounds);
                else list.Add(new Spot { bounds = bounds, facing = Quaternion.Euler(0f, pair.Value[0].eulerAngles.y, 0f) });
            }
            foreach (var pair in spots)
                foreach (var spot in pair.Value)
                    SZAssets.Replace(pair.Key, spot.bounds, spot.facing, parent);
        }

        static void BuildEnvironment(SZLevelData data, Transform parent)
        {
            var env = data.environment;
            if (env != null)
            {
                RenderSettings.ambientMode = UnityEngine.Rendering.AmbientMode.Trilight;
                RenderSettings.fogMode = FogMode.ExponentialSquared;
                RenderSettings.fog = env.fog;
                SZOutsideLook.Show(env, env, 0f);
                if (data.outside != null && data.outside.ambient != null && data.outside.ambient.Length >= 3)
                    parent.gameObject.AddComponent<SZOutsideLook>().Set(env, data.outside);
            }
            RenderSettings.skybox = null;

            if (data.moon != null && data.moon.r != null && data.moon.r.Length == 4)
            {
                var moon = new GameObject("Moon").AddComponent<Light>();
                moon.transform.SetParent(parent);
                moon.type = LightType.Directional;
                // Godot lights shine along their -Z, Unity lights along +Z.
                moon.transform.rotation = SZLevelData.Q(data.moon.r) * Quaternion.Euler(0f, 180f, 0f);
                moon.color = SZLevelData.C(data.moon.color);
                moon.intensity = data.moon.energy;
                moon.shadows = LightShadows.Soft;
                moon.shadowStrength = 0.85f;
                moon.gameObject.AddComponent<SZMoon>();  // no moonlight underground
            }
            SZGraphics.DarkReflections(new Color(0.02f, 0.025f, 0.035f));
        }

        static void BuildLights(SZLevelData data, Transform parent)
        {
            var root = new GameObject("Lights").transform;
            root.SetParent(parent);
            int shadows = 0;
            CarLights(data, root);
            for (int i = 0; i < data.lights.Length; i++)
            {
                var l = data.lights[i];
                var go = new GameObject(l.spot ? "SpotLight" : "PointLight");
                go.transform.SetParent(root);
                go.transform.SetPositionAndRotation(SZLevelData.V(l.p), SZLevelData.Q(l.r) * Quaternion.Euler(0f, 180f, 0f));
                var light = go.AddComponent<Light>();
                light.type = l.spot ? LightType.Spot : LightType.Point;
                light.color = SZLevelData.C(l.color);
                light.intensity = l.energy * EnergyToIntensity;
                light.range = Mathf.Max(l.range, 0.5f);
                if (l.spot) light.spotAngle = Mathf.Clamp(l.angle * 2f, 1f, 179f);
                if (l.shadow && shadows < MaxShadowLights)
                {
                    light.shadows = LightShadows.Soft;
                    light.shadowBias = 0.03f;
                    light.shadowNormalBias = 0.3f;
                    shadows++;
                }
                light.renderMode = LightRenderMode.Auto;
                if (l.flicker >= 0f) go.AddComponent<SZFlicker>().brokenness = l.flicker;
                if (l.pulse) go.AddComponent<SZPulse>();
                if (l.swings)
                {
                    var hook = new GameObject("LampHook").transform;
                    hook.SetParent(root);
                    hook.position = go.transform.position + Vector3.up * CableLength;
                    go.transform.SetParent(hook, true);
                    if (LampParts.TryGetValue(i, out var bits))
                        foreach (var part in bits) part.SetParent(hook, true);
                    SwingingLamps.Add(hook);
                }
                // A puzzle's lights (a room's power) stay dark until it's solved.
                if (l.group >= 0)
                {
                    light.enabled = false;
                    if (!LightGroups.TryGetValue(l.group, out var group)) LightGroups[l.group] = group = new List<Light>();
                    group.Add(light);
                }
            }
        }

        // The team left the car's lights on: they shine at the gate.
        static void CarLights(SZLevelData data, Transform root)
        {
            var car = data.team_car;
            if (car == null || car.p == null || car.p.Length != 3) return;
            var turn = SZLevelData.Q(car.r);
            for (int side = -1; side <= 1; side += 2)
            {
                var beam = new GameObject("CarHeadlight").AddComponent<Light>();
                beam.transform.SetParent(root);
                // (the front of the car is -Z)
                beam.transform.SetPositionAndRotation(SZLevelData.V(car.p) + turn * new Vector3(side * 0.66f, 0.72f, -2.75f), turn * Quaternion.Euler(-0.7f, 180f, 0f));
                beam.type = LightType.Spot;
                beam.range = 17f;
                beam.spotAngle = 50f;
                beam.color = new Color(1f, 0.90f, 0.76f);
                beam.intensity = 3f;
                if (side > 0) beam.shadows = LightShadows.Soft;
                var tail = new GameObject("CarTaillight").AddComponent<Light>();
                tail.transform.SetParent(root);
                tail.transform.position = SZLevelData.V(car.p) + turn * new Vector3(side * 0.66f, 0.85f, 2.95f);
                tail.range = 3.6f;
                tail.color = new Color(1f, 0.06f, 0.03f);
                tail.intensity = 1.2f;
            }
        }

        static void BuildLabels(SZLevelData data, Transform parent)
        {
            var root = new GameObject("Signs").transform;
            root.SetParent(parent);
            var font = Resources.GetBuiltinResource<Font>("LegacyRuntime.ttf");
            foreach (var l in data.labels)
            {
                if (string.IsNullOrWhiteSpace(l.text)) continue;
                var go = new GameObject("Sign");
                go.transform.SetParent(root);
                // Godot text faces +Z; Unity's TextMesh faces -Z.
                go.transform.SetPositionAndRotation(SZLevelData.V(l.p), SZLevelData.Q(l.r) * Quaternion.Euler(0f, 180f, 0f));
                var text = go.AddComponent<TextMesh>();
                text.text = l.text;
                text.font = font;
                text.fontSize = 64;
                // TextMesh letters are about characterSize * fontSize / 10 tall.
                text.characterSize = Mathf.Max(l.size, 0.01f) / (text.fontSize * 0.1f) * 0.9f;
                text.anchor = TextAnchor.MiddleCenter;
                text.alignment = TextAlignment.Center;
                text.color = SZLevelData.C(l.color);
                go.GetComponent<MeshRenderer>().sharedMaterial = l.lit ? PaintedSign(font) : font.material;
                if (l.billboard) go.AddComponent<SZBillboard>();
                if (l.source >= 0) go.AddComponent<SZCodeLabel>().Data = l;  // shows a puzzle's code
            }
        }

        // Painted letters: dark until a light shines on them, and walls hide them.
        static Material _paint;

        static Material PaintedSign(Font font)
        {
            if (_paint != null) return _paint;
            var shader = Resources.Load<Shader>("Shaders/SZSign");
            if (shader == null || !shader.isSupported) return font.material;
            _paint = new Material(shader) { mainTexture = font.material.mainTexture };
            // Unity makes the letter picture bigger when new letters are needed.
            Font.textureRebuilt += f => { if (f == font && _paint != null) _paint.mainTexture = f.material.mainTexture; };
            return _paint;
        }

        // Blood, rust and grime. Each one is a small sheet laid on the wall or
        // floor; the parts that would hang over a doorway are left out.
        // (Call when the level's colliders are ready.)
        public static void BuildStains(SZLevelData data, Transform parent)
        {
            var shader = Resources.Load<Shader>("Shaders/SZStain");
            if (data.stains == null || shader == null || !shader.isSupported) return;
            var root = new GameObject("Stains").transform;
            root.SetParent(parent);
            var materials = new Dictionary<string, Material>();
            const int Cells = 8;
            foreach (var s in data.stains)
            {
                var tint = SZLevelData.C(s.color);  // (painted stripes are in their room's color)
                var key = s.tex + ColorUtility.ToHtmlStringRGB(tint);
                if (!materials.TryGetValue(key, out var mat))
                {
                    var tex = Resources.Load<Texture2D>("Textures/Stains/" + s.tex) ?? Resources.Load<Texture2D>("Textures/StainsPrivate/" + s.tex);
                    if (tex == null) continue;
                    materials[key] = mat = new Material(shader) { mainTexture = tex, color = tint };
                    mat.SetFloat("_Glossiness", s.tex.StartsWith("blood") ? 0.65f : 0.1f);  // wet blood
                }
                Vector3 at = SZLevelData.V(s.p);
                var turn = SZLevelData.Q(s.r);
                Vector3 across = turn * Vector3.right, down = turn * Vector3.forward, outward = turn * Vector3.up;
                var spots = new Vector3[Cells + 1, Cells + 1];
                var good = new bool[Cells + 1, Cells + 1];
                for (int i = 0; i <= Cells; i++)
                    for (int j = 0; j <= Cells; j++)
                    {
                        var from = at + across * ((i / (float)Cells - 0.5f) * s.size[0]) + down * ((j / (float)Cells - 0.5f) * s.size[1]) + outward * 0.2f;
                        if (!Physics.Raycast(from, -outward, out var hit, 0.4f, ~0, QueryTriggerInteraction.Ignore)) continue;
                        if (Vector3.Dot(hit.normal, outward) < 0.9f) continue;
                        good[i, j] = true;
                        spots[i, j] = hit.point + outward * 0.006f;
                    }
                var verts = new List<Vector3>();
                var normals = new List<Vector3>();
                var uvs = new List<Vector2>();
                var tris = new List<int>();
                for (int i = 0; i < Cells; i++)
                    for (int j = 0; j < Cells; j++)
                    {
                        if (!good[i, j] || !good[i + 1, j] || !good[i, j + 1] || !good[i + 1, j + 1]) continue;
                        int n = verts.Count;
                        for (int k = 0; k < 4; k++)
                        {
                            int x = i + (k & 1), y = j + (k >> 1);
                            verts.Add(spots[x, y]);
                            normals.Add(outward);
                            // (Godot is mirrored left to right, so the picture is too.)
                            uvs.Add(new Vector2(1f - x / (float)Cells, 1f - y / (float)Cells));
                        }
                        bool facing = Vector3.Dot(Vector3.Cross(verts[n + 1] - verts[n], verts[n + 2] - verts[n]), outward) > 0f;
                        tris.AddRange(facing ? new[] { n, n + 1, n + 2, n + 1, n + 3, n + 2 } : new[] { n, n + 2, n + 1, n + 1, n + 2, n + 3 });
                    }
                if (tris.Count == 0) continue;
                var mesh = new Mesh { name = s.tex };
                mesh.SetVertices(verts);
                mesh.SetNormals(normals);
                mesh.SetUVs(0, uvs);
                mesh.SetTriangles(tris, 0);
                mesh.RecalculateBounds();
                var go = new GameObject("Stain " + s.tex);
                go.transform.SetParent(root, false);
                go.AddComponent<MeshFilter>().sharedMesh = mesh;
                var renderer = go.AddComponent<MeshRenderer>();
                renderer.sharedMaterial = mat;
                renderer.shadowCastingMode = UnityEngine.Rendering.ShadowCastingMode.Off;
            }
        }

        // Invisible colliders for props (desks, cabinets, barrels...).
        static void BuildColliders(SZLevelData data, Transform parent)
        {
            var root = new GameObject("PropColliders").transform;
            root.SetParent(parent);
            foreach (var c in data.colliders)
            {
                var go = new GameObject("Collider");
                go.transform.SetParent(root);
                AddMoverPart(c.mover, go.transform);
                go.transform.SetPositionAndRotation(SZLevelData.V(c.p), SZLevelData.Q(c.r));
                if (c.box != null && c.box.Length == 3)
                {
                    go.AddComponent<BoxCollider>().size = new Vector3(c.box[0], c.box[1], c.box[2]);
                }
                else if (c.cylinder != null && c.cylinder.Length == 2)
                {
                    var capsule = go.AddComponent<CapsuleCollider>();
                    capsule.radius = c.cylinder[0];
                    capsule.height = Mathf.Max(c.cylinder[1], c.cylinder[0] * 2f);
                }
            }
        }
    }
}

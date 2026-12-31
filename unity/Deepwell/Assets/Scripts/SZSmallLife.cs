using System.Collections.Generic;
using UnityEngine;

// Small things that move, so the station never feels like a picture: dust in
// the air, dripping water, lamps that sway, and rats. The same as the Godot
// version's scripts/environment/small_life.gd. Everyone sees their own.
namespace Deepwell
{
    public class SZSmallLife : MonoBehaviour
    {
        public const float Near = 16f;  // further away than this, nothing here moves

        class Drip
        {
            public Vector3 top, ground;
            public float gap, wait, fall = -1f, ringAge = 9f;
            public Transform drop, ring;
            public Material shine;
            public AudioSource sound;
        }

        class Lamp
        {
            public Transform hook;
            public float size, speed, phase, way, push;
        }

        readonly List<Drip> _drips = new List<Drip>();
        readonly List<Lamp> _lamps = new List<Lamp>();
        readonly List<SZRat> _rats = new List<SZRat>();
        ParticleSystem _dust;
        float _creakWait = 8f;

        public static SZSmallLife Create(SZLevelData data, Transform parent)
        {
            var go = new GameObject("SmallLife");
            go.transform.SetParent(parent, false);
            var life = go.AddComponent<SZSmallLife>();
            life.MakeDust();
            foreach (var d in data.drips ?? new DripData[0]) life.MakeDrip(d);
            foreach (var r in data.rats ?? new RatData[0]) life._rats.Add(SZRat.Create(SZLevelData.V(r.a), SZLevelData.V(r.b), go.transform));
            foreach (var hook in SZLevelBuilder.SwingingLamps)
                life._lamps.Add(new Lamp
                {
                    hook = hook, size = Random.Range(0.03f, 0.10f), speed = Random.Range(1.5f, 2.1f),
                    phase = Random.value * Mathf.PI * 2f, way = Random.value * Mathf.PI * 2f
                });
            return life;
        }

        void Update()
        {
            var cam = Camera.main;
            if (cam == null) return;
            Vector3 eye = cam.transform.position;
            // Indoors only: underground, or inside the station's walls.
            bool inside = eye.y < -1f || (eye.y < 3.2f && eye.z < 0f && eye.z > -16f && eye.x > -10f && eye.x < 18f);
            _dust.transform.position = eye;
            var emission = _dust.emission;
            if (emission.enabled != inside)
            {
                emission.enabled = inside;
                if (!inside) _dust.Clear();
            }
            foreach (var d in _drips) Fall(d, eye);
            foreach (var l in _lamps) Swing(l, eye);
            foreach (var r in _rats) r.Live(eye, cam.transform.forward);
        }

        // ------------------------------------------------------------ dust

        static Texture2D _dot;

        static Texture2D SoftDot()
        {
            if (_dot != null) return _dot;
            const int n = 32;
            _dot = new Texture2D(n, n, TextureFormat.RGBA32, true) { wrapMode = TextureWrapMode.Clamp };
            for (int y = 0; y < n; y++)
                for (int x = 0; x < n; x++)
                {
                    float away = new Vector2((x + 0.5f) / n - 0.5f, (y + 0.5f) / n - 0.5f).magnitude * 2f;
                    _dot.SetPixel(x, y, new Color(1f, 1f, 1f, Mathf.SmoothStep(1f, 0f, away)));
                }
            _dot.Apply();
            return _dot;
        }

        void MakeDust()
        {
            var go = new GameObject("Dust");
            go.transform.SetParent(transform, false);
            _dust = go.AddComponent<ParticleSystem>();
            _dust.Stop();
            var main = _dust.main;
            main.simulationSpace = ParticleSystemSimulationSpace.World;
            main.startLifetime = new ParticleSystem.MinMaxCurve(6f, 11f);
            main.startSpeed = 0f;
            main.startSize = new ParticleSystem.MinMaxCurve(0.006f, 0.018f);
            main.startColor = new Color(0.85f, 0.80f, 0.70f, 0.55f);
            main.maxParticles = 400;
            var emission = _dust.emission;
            emission.rateOverTime = 40f;
            var shape = _dust.shape;
            shape.shapeType = ParticleSystemShapeType.Box;
            shape.scale = new Vector3(11f, 3.6f, 11f);
            var speed = _dust.velocityOverLifetime;
            speed.enabled = true;
            speed.space = ParticleSystemSimulationSpace.World;
            speed.x = new ParticleSystem.MinMaxCurve(-0.05f, 0.05f);
            speed.y = new ParticleSystem.MinMaxCurve(-0.05f, 0.02f);
            speed.z = new ParticleSystem.MinMaxCurve(-0.05f, 0.05f);
            var fade = _dust.colorOverLifetime;
            fade.enabled = true;
            var gradient = new Gradient();
            gradient.SetKeys(new[] { new GradientColorKey(Color.white, 0f), new GradientColorKey(Color.white, 1f) },
                new[] { new GradientAlphaKey(0f, 0f), new GradientAlphaKey(1f, 0.2f), new GradientAlphaKey(1f, 0.8f), new GradientAlphaKey(0f, 1f) });
            fade.color = gradient;
            var look = go.GetComponent<ParticleSystemRenderer>();
            look.shadowCastingMode = UnityEngine.Rendering.ShadowCastingMode.Off;
            look.receiveShadows = false;
            var shader = Resources.Load<Shader>("Shaders/SZDust");
            if (shader == null || !shader.isSupported) shader = Shader.Find("Sprites/Default");
            look.sharedMaterial = new Material(shader) { mainTexture = SoftDot() };
            _dust.Play();
        }

        // ------------------------------------------------------------ dripping water

        static GameObject Piece(PrimitiveType kind, string name, Transform parent, Material look)
        {
            var go = GameObject.CreatePrimitive(kind);
            go.name = name;
            var collider = go.GetComponent<Collider>();
            collider.enabled = false;
            Destroy(collider);
            go.transform.SetParent(parent, false);
            var renderer = go.GetComponent<Renderer>();
            renderer.sharedMaterial = look;
            renderer.shadowCastingMode = UnityEngine.Rendering.ShadowCastingMode.Off;
            return go;
        }

        static Material _water;

        // Flat on the floor, fading out at the edge.
        static Material Flat(Texture2D picture, Color color, float wet)
        {
            var shader = Resources.Load<Shader>("Shaders/SZStain");
            if (shader == null || !shader.isSupported) return new Material(Shader.Find("Sprites/Default")) { mainTexture = picture, color = color };
            var mat = new Material(shader) { mainTexture = picture, color = color };
            mat.SetFloat("_Glossiness", wet);
            return mat;
        }

        static Texture2D _hoop;

        static Texture2D Hoop()
        {
            if (_hoop != null) return _hoop;
            const int n = 64;
            _hoop = new Texture2D(n, n, TextureFormat.RGBA32, true) { wrapMode = TextureWrapMode.Clamp };
            for (int y = 0; y < n; y++)
                for (int x = 0; x < n; x++)
                {
                    float away = new Vector2((x + 0.5f) / n - 0.5f, (y + 0.5f) / n - 0.5f).magnitude * 2f;
                    _hoop.SetPixel(x, y, new Color(1f, 1f, 1f, Mathf.Clamp01(1f - Mathf.Abs(away - 0.88f) / 0.09f)));
                }
            _hoop.Apply();
            return _hoop;
        }

        void MakeDrip(DripData data)
        {
            if (_water == null) _water = SZGraphics.Lit(new Color(0.55f, 0.60f, 0.62f), 0.9f);
            var d = new Drip { top = SZLevelData.V(data.top), ground = SZLevelData.V(data.ground), gap = data.gap, wait = Random.value * 3f };
            d.drop = Piece(PrimitiveType.Sphere, "Drop", transform, _water).transform;
            d.drop.gameObject.SetActive(false);
            var puddle = Piece(PrimitiveType.Quad, "Puddle", transform, Flat(SoftDot(), new Color(0.015f, 0.016f, 0.017f, 0.85f), 0.95f)).transform;
            puddle.SetPositionAndRotation(d.ground + Vector3.up * 0.012f, Quaternion.Euler(90f, 0f, 0f));
            puddle.localScale = Vector3.one * Random.Range(0.5f, 0.95f);
            d.shine = Flat(Hoop(), new Color(0.6f, 0.65f, 0.68f, 0f), 0.9f);
            d.ring = Piece(PrimitiveType.Quad, "Ring", transform, d.shine).transform;
            d.ring.SetPositionAndRotation(d.ground + Vector3.up * 0.016f, Quaternion.Euler(90f, 0f, 0f));
            d.ring.gameObject.SetActive(false);
            var speaker = new GameObject("DripSound");
            speaker.transform.SetParent(transform, false);
            speaker.transform.position = d.ground;
            d.sound = SZAudio.Attach(speaker, "water_drip", 0.35f, 9f);
            _drips.Add(d);
        }

        void Fall(Drip d, Vector3 eye)
        {
            if ((eye - d.ground).sqrMagnitude > Near * Near)
            {
                if (d.drop.gameObject.activeSelf) d.drop.gameObject.SetActive(false);
                if (d.ring.gameObject.activeSelf) d.ring.gameObject.SetActive(false);
                return;
            }
            var bead = new Vector3(0.022f, 0.05f, 0.022f);
            if (d.fall < 0f)
            {
                // it grows at the ceiling, then lets go
                d.wait -= Time.deltaTime;
                d.drop.gameObject.SetActive(d.wait < 0.7f);
                d.drop.position = d.top;
                d.drop.localScale = bead * Mathf.Clamp(1f - d.wait / 0.7f, 0.1f, 1f);
                if (d.wait <= 0f) d.fall = 0f;
            }
            else
            {
                d.fall += Time.deltaTime;
                d.drop.localScale = Vector3.Scale(bead, new Vector3(0.8f, 1.3f, 0.8f));
                d.drop.position = d.top + Vector3.down * (4.9f * d.fall * d.fall);
                if (d.drop.position.y <= d.ground.y)
                {
                    d.drop.gameObject.SetActive(false);
                    d.fall = -1f;
                    d.wait = d.gap * Random.Range(0.7f, 1.3f);
                    d.ringAge = 0f;
                    d.sound.pitch = Random.Range(0.85f, 1.2f);
                    d.sound.Play();
                }
            }
            d.ringAge += Time.deltaTime;
            bool rippling = d.ringAge < 0.8f;
            if (d.ring.gameObject.activeSelf != rippling) d.ring.gameObject.SetActive(rippling);
            if (!rippling) return;
            float k = d.ringAge / 0.8f;
            d.ring.localScale = Vector3.one * (0.04f + 0.40f * k);
            var c = d.shine.color;
            c.a = 0.5f * (1f - k);
            d.shine.color = c;
        }

        // ------------------------------------------------------------ swinging lamps

        // They sway a little all the time, and more when somebody walks under them.
        void Swing(Lamp l, Vector3 eye)
        {
            if (l.hook == null || (l.hook.position - eye).sqrMagnitude > Near * Near) return;
            Vector3 gap = l.hook.position - eye;
            bool under = new Vector2(gap.x, gap.z).magnitude < 1.6f && Mathf.Abs(gap.y) < 3.5f;
            l.push = under ? Mathf.Min(l.push + Time.deltaTime * 0.25f, 0.16f) : Mathf.Max(l.push - Time.deltaTime * 0.012f, 0f);
            float angle = (l.size + l.push) * Mathf.Sin(Time.time * l.speed + l.phase) * Mathf.Rad2Deg;
            float way = l.way + Time.time * 0.05f;
            l.hook.rotation = Quaternion.AngleAxis(angle, new Vector3(Mathf.Cos(way), 0f, Mathf.Sin(way)));
            _creakWait -= Time.deltaTime * (0.2f + l.push * 6f);
            if (_creakWait > 0f) return;
            _creakWait = Random.Range(12f, 30f);
            SZAudio.PlayAt("metal_creak", l.hook.position, 0.1f, 12f);
        }
    }

    // One rat. It sniffs about at one end of its way; when somebody comes near (or shines a
    // light at it) it squeaks and runs to the other end, and stays gone for a while.
    public class SZRat : MonoBehaviour
    {
        enum State { Sniff, Run, Gone }

        readonly Vector3[] _ends = new Vector3[2];
        State _state;
        int _at;
        float _left, _time, _turn;
        Transform _body, _head;
        readonly List<Transform> _tail = new List<Transform>();
        readonly List<Transform> _legs = new List<Transform>();
        AudioSource _sound;

        public static SZRat Create(Vector3 a, Vector3 b, Transform parent)
        {
            var go = new GameObject("Rat");
            go.transform.SetParent(parent, false);
            var rat = go.AddComponent<SZRat>();
            rat._ends[0] = a;
            rat._ends[1] = b;
            rat.Make();
            return rat;
        }

        static Texture2D _hair;
        static Material _skin, _eye;

        // Streaks of greasy hair running along the body.
        static Texture2D Hair()
        {
            if (_hair != null) return _hair;
            const int w = 128, h = 128;
            _hair = new Texture2D(w, h, TextureFormat.RGB24, true) { wrapMode = TextureWrapMode.Repeat };
            for (int y = 0; y < h; y++)
                for (int x = 0; x < w; x++)
                {
                    float bend = Mathf.PerlinNoise(x * 0.06f, y * 0.05f) * 6f;
                    float hair = Mathf.PerlinNoise((x + bend) * 0.75f, y * 0.10f);
                    float clump = Mathf.PerlinNoise(x * 0.12f + 40f, y * 0.06f);
                    float v = Mathf.Clamp01(0.35f + 0.9f * hair * hair + 0.35f * clump);
                    _hair.SetPixel(x, y, new Color(v, v, v));
                }
            _hair.Apply();
            return _hair;
        }

        void Make()
        {
            if (_skin == null) _skin = SZGraphics.Lit(new Color(0.42f, 0.27f, 0.23f), 0.35f);
            if (_eye == null) _eye = SZGraphics.Lit(new Color(0.09f, 0.012f, 0.01f), 0.95f);
            var fur = SZGraphics.Lit(new[] { new Color(0.24f, 0.19f, 0.155f), new Color(0.18f, 0.17f, 0.165f), new Color(0.29f, 0.225f, 0.17f) }[Random.Range(0, 3)], 0.25f);
            fur.mainTexture = Hair();
            _body = Child("Body", transform, Vector3.zero);
            // Hunched back, big behind, narrow neck. Each ring: how far along (+ is forward), how high, how wide, how tall.
            Skinned(_body, new[,] {
                { 0.112f, 0.050f, 0.016f, 0.016f }, { 0.095f, 0.049f, 0.023f, 0.024f }, { 0.070f, 0.047f, 0.029f, 0.030f }, { 0.040f, 0.049f, 0.033f, 0.036f },
                { 0.005f, 0.053f, 0.039f, 0.043f }, { -0.030f, 0.054f, 0.045f, 0.047f }, { -0.060f, 0.050f, 0.043f, 0.044f }, { -0.082f, 0.043f, 0.033f, 0.034f },
                { -0.098f, 0.036f, 0.018f, 0.019f }, { -0.106f, 0.033f, 0.006f, 0.006f } }, fur);
            _head = Child("Head", _body, new Vector3(0f, 0.050f, 0.092f));
            Skinned(_head, new[,] {
                { 0.069f, -0.005f, 0.003f, 0.003f }, { 0.060f, -0.005f, 0.007f, 0.008f }, { 0.044f, -0.003f, 0.013f, 0.014f }, { 0.026f, 0.000f, 0.020f, 0.021f },
                { 0.008f, 0.002f, 0.025f, 0.025f }, { -0.010f, 0.001f, 0.022f, 0.023f }, { -0.022f, -0.001f, 0.012f, 0.014f } }, fur);
            Ball(_head, new Vector3(0f, -0.004f, 0.068f), Vector3.one * 0.009f, _skin);
            for (int side = -1; side <= 1; side += 2)
            {
                Ball(_head, new Vector3(side * 0.020f, 0.023f, -0.006f), new Vector3(0.023f, 0.024f, 0.006f), _skin);
                Ball(_head, new Vector3(side * 0.018f, 0.009f, 0.028f), Vector3.one * 0.009f, _eye);
            }
            var last = _body;
            for (int i = 0; i < 7; i++)
            {
                var piece = Child("Tail", last, i == 0 ? new Vector3(0f, 0.032f, -0.095f) : new Vector3(0f, 0f, -0.026f));
                Bar(piece, Vector3.zero, new Vector3(0f, -0.001f, -0.028f), 0.0052f - i * 0.0006f);
                _tail.Add(piece);
                last = piece;
            }
            for (int i = 0; i < 4; i++)
            {
                var leg = Child("Leg", _body, new Vector3(i % 2 == 1 ? -0.032f : 0.032f, 0.026f, i < 2 ? 0.055f : -0.055f));
                Bar(leg, Vector3.zero, new Vector3(0f, -0.024f, 0.004f), 0.006f);
                Ball(leg, new Vector3(0f, -0.024f, 0.010f), new Vector3(0.011f, 0.006f, 0.022f), _skin);
                _legs.Add(leg);
            }
            transform.localScale = Vector3.one * Random.Range(1.15f, 1.5f);
            _sound = SZAudio.Attach(gameObject, "rat_squeak", 0.6f, 14f);
            _time = Random.value * 20f;
            _at = Random.Range(0, 2);
            SitDown();
        }

        static Transform Child(string name, Transform parent, Vector3 at)
        {
            var go = new GameObject(name);
            go.transform.SetParent(parent, false);
            go.transform.localPosition = at;
            return go.transform;
        }

        static void Plain(GameObject go, Transform parent, Material look)
        {
            var collider = go.GetComponent<Collider>();
            collider.enabled = false;
            Destroy(collider);
            go.transform.SetParent(parent, false);
            var renderer = go.GetComponent<Renderer>();
            renderer.sharedMaterial = look;
            renderer.shadowCastingMode = UnityEngine.Rendering.ShadowCastingMode.Off;
        }

        static void Ball(Transform parent, Vector3 at, Vector3 size, Material look)
        {
            var go = GameObject.CreatePrimitive(PrimitiveType.Sphere);
            Plain(go, parent, look);
            go.transform.localPosition = at;
            go.transform.localScale = size;
        }

        static void Bar(Transform parent, Vector3 a, Vector3 b, float radius)
        {
            var go = GameObject.CreatePrimitive(PrimitiveType.Cylinder);
            Plain(go, parent, _skin);
            go.transform.localPosition = (a + b) / 2f;
            go.transform.localRotation = Quaternion.FromToRotation(Vector3.up, b - a);
            go.transform.localScale = new Vector3(radius * 2f, (b - a).magnitude / 2f, radius * 2f);
        }

        // One smooth skin pulled over a row of rings, front to back.
        static void Skinned(Transform parent, float[,] rings, Material look)
        {
            const int Sides = 14;
            int count = rings.GetLength(0);
            var verts = new List<Vector3>();
            var uvs = new List<Vector2>();
            var tris = new List<int>();
            for (int r = 0; r < count; r++)
                for (int k = 0; k <= Sides; k++)
                {
                    float a = Mathf.PI * 2f * k / Sides;
                    verts.Add(new Vector3(Mathf.Sin(a) * rings[r, 2], rings[r, 1] + Mathf.Cos(a) * rings[r, 3], rings[r, 0]));
                    uvs.Add(new Vector2(k / (float)Sides, rings[r, 0] * 5f));
                }
            for (int r = 0; r < count - 1; r++)
                for (int k = 0; k < Sides; k++)
                {
                    int a = r * (Sides + 1) + k, b = a + 1, c = a + Sides + 1, d = c + 1;
                    tris.AddRange(new[] { a, b, c, b, d, c });
                }
            var mesh = new Mesh { name = "RatSkin" };
            mesh.SetVertices(verts);
            mesh.SetUVs(0, uvs);
            mesh.SetTriangles(tris, 0);
            mesh.RecalculateNormals();
            // (The first and last corner of a ring are the same place: no seam down the back.)
            var normals = mesh.normals;
            for (int r = 0; r < count; r++)
            {
                int first = r * (Sides + 1), end = first + Sides;
                normals[first] = normals[end] = (normals[first] + normals[end]).normalized;
            }
            mesh.normals = normals;
            mesh.RecalculateBounds();
            var go = new GameObject("Skin");
            go.transform.SetParent(parent, false);
            go.AddComponent<MeshFilter>().sharedMesh = mesh;
            var renderer = go.AddComponent<MeshRenderer>();
            renderer.sharedMaterial = look;
            renderer.shadowCastingMode = UnityEngine.Rendering.ShadowCastingMode.Off;
        }

        void SitDown()
        {
            _state = State.Sniff;
            // not right at its hole: a little way out
            transform.position = Vector3.Lerp(_ends[_at], _ends[1 - _at], Random.Range(0.05f, 0.3f));
            _turn = Random.value * 360f;
            _body.gameObject.SetActive(true);
            Pose(0f);
        }

        // SZSmallLife calls this every frame.
        public void Live(Vector3 eye, Vector3 looking)
        {
            float gap = Vector3.Distance(transform.position, eye);
            if (_state == State.Gone)
            {
                _left -= Time.deltaTime;
                if (_left <= 0f && gap > 9f) SitDown();
                return;
            }
            // From far off you can't see it: don't draw it.
            bool close = gap < SZSmallLife.Near;
            if (_body.gameObject.activeSelf != close) _body.gameObject.SetActive(close);
            if (!close && _state == State.Sniff) return;
            _time += Time.deltaTime;
            if (_state == State.Sniff)
            {
                bool seen = Vector3.Dot((transform.position - eye).normalized, looking) > 0.94f;
                if (gap < 2.6f || (seen && gap < 5.5f))
                {
                    _state = State.Run;
                    _sound.pitch = Random.Range(0.9f, 1.25f);
                    _sound.Play();
                }
                // nose up, nose down, a step, look around
                _head.localRotation = Quaternion.Euler(-14f * Mathf.Sin(_time * 1.3f) - 3f * Mathf.Sin(_time * 23f), 28f * Mathf.Sin(_time * 0.7f) * Mathf.Sin(_time * 0.31f), 0f);
                if (_time % 5f < 0.5f)
                {
                    _turn += Time.deltaTime * 100f * Mathf.Sin(_time * 0.37f);
                    transform.position += Quaternion.Euler(0f, _turn, 0f) * Vector3.forward * (Time.deltaTime * 0.10f);
                }
                Pose(0f);
                return;
            }
            Vector3 way = _ends[1 - _at] - transform.position;
            if (way.magnitude < 0.12f)
            {
                _at = 1 - _at;
                _state = State.Gone;
                _left = Random.Range(25f, 70f);
                _body.gameObject.SetActive(false);
                return;
            }
            _turn = Mathf.LerpAngle(_turn, Mathf.Atan2(way.x, way.z) * Mathf.Rad2Deg + 7f * Mathf.Sin(_time * 9f), Mathf.Min(Time.deltaTime * 14f, 1f));
            transform.position += way.normalized * Mathf.Min(Time.deltaTime * 3.4f, way.magnitude);
            _head.localRotation = Quaternion.identity;
            Pose(1f);
        }

        void Pose(float run)
        {
            transform.rotation = Quaternion.Euler(0f, _turn, 0f);
            _body.localPosition = new Vector3(0f, 0.010f * run * Mathf.Abs(Mathf.Sin(_time * 24f)), 0f);
            _body.localRotation = Quaternion.Euler(6f * run * Mathf.Sin(_time * 24f), 0f, 0f);
            for (int i = 0; i < _legs.Count; i++)
                _legs[i].localRotation = Quaternion.Euler(52f * run * Mathf.Sin(_time * 48f + (i == 0 || i == 3 ? 0f : Mathf.PI)), 0f, 0f);
            for (int i = 0; i < _tail.Count; i++)
                _tail[i].localRotation = Quaternion.Euler(i > 0 ? -2f : -8f, 9f * Mathf.Sin(_time * (2f + 9f * run) - i * 0.8f), 0f);
        }
    }
}

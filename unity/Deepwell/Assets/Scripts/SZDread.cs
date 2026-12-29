using System.Collections;
using System.Collections.Generic;
using UnityEngine;

// Makes the game scarier (the same as scripts/chapters/dread.gd in Godot).
// Each player gets their own scares:
//  1. A HEARTBEAT, faster and louder the closer the monster is, with red
//     edges on the screen. (Not when he's sneaking up on you.)
//  2. Now and then: knocks, breathing behind you, dying lights, a far-off
//     crash, or a tall dark shape that's gone when you look straight at it.
namespace Deepwell
{
    public class SZDread : MonoBehaviour
    {
        const float HeartRange = 22f;

        static float _pulse;       // how red the edges are right now
        static Texture2D _edges;

        AudioSource _heart;
        float _fear, _beat, _nextScare;
        GameObject _figure;
        float _figureAge;

        void Start()
        {
            _pulse = 0f;
            _nextScare = Time.time + Random.Range(25f, 45f);
            _heart = gameObject.AddComponent<AudioSource>();
            _heart.clip = Thump();
            _heart.spatialBlend = 0f;
            _heart.playOnAwake = false;
            _heart.ignoreListenerVolume = true;  // the "tense quiet" doesn't mute your heart
        }

        void OnDestroy() => _pulse = 0f;

        static SZPlayer Me => SZWorld.Instance != null ? SZWorld.Instance.Local : null;

        void Update()
        {
            var me = Me;
            if (me == null) return;
            bool live = !SZCutscene.Playing && !SZGame.Paused;
            Heart(me, live);
            Figure(me);
            if (!live || me.HidingIn != null || Time.time < _nextScare) return;
            _nextScare = Time.time + Random.Range(28f, 55f);
            switch (Random.Range(0, 9))
            {
                case 0: StartCoroutine(Knocks()); break;
                case 1: SoundAt("monster_breath", 1.4f, 180f + Random.Range(-30f, 30f), 1f); break;
                case 2: SoundAt("skitter", 6f, Random.Range(-150f, 150f), 1f); break;
                case 3: StartCoroutine(Crash()); break;
                case 4: StartCoroutine(LightsDie(me)); break;
                case 5:
                case 6: SoundAt("creep_roar_far", 14f, Random.Range(70f, 290f), 1f); break;  // it's awake, somewhere
                default: ShowFigure(me); break;
            }
        }

        // ---------------------------------------------------------------- heartbeat

        void Heart(SZPlayer me, bool live)
        {
            float target = 0f;
            var monster = SZWorld.Instance.Monster;
            if (live && monster != null && monster.Mode != SZMonster.State.Stalk)
                target = 1f - Mathf.Clamp01(Vector3.Distance(monster.transform.position, me.transform.position) / HeartRange);
            _fear = Mathf.MoveTowards(_fear, target, Time.deltaTime * (target > _fear ? 0.6f : 0.25f));
            if (_fear < 0.05f)
            {
                _pulse = Mathf.MoveTowards(_pulse, 0f, Time.deltaTime * 2f);
                return;
            }
            _beat -= Time.deltaTime;
            if (_beat > 0f)
            {
                _pulse = Mathf.MoveTowards(_pulse, 0.12f * _fear, Time.deltaTime * 1.6f);
                return;
            }
            _beat = 60f / Mathf.Lerp(62f, 150f, _fear);
            _heart.volume = Mathf.Lerp(0.08f, 1f, _fear) * SZGame.MasterVolume;
            _heart.pitch = Mathf.Lerp(0.9f, 1.15f, _fear);
            _heart.Play();
            _pulse = Mathf.Lerp(0.25f, 0.9f, _fear);
        }

        // "Lub-dub": two short low tones that drop in pitch.
        static AudioClip Thump()
        {
            const int rate = 22050;
            var data = new float[(int)(rate * 0.4f)];
            for (int i = 0; i < data.Length; i++)
            {
                float t = i / (float)rate;
                float v = Mathf.Sin(Mathf.PI * 2f * (62f + 70f * Mathf.Exp(-t * 30f)) * t) * Mathf.Exp(-t * 14f);
                float u = t - 0.16f;
                if (u > 0f) v += Mathf.Sin(Mathf.PI * 2f * (54f + 50f * Mathf.Exp(-u * 30f)) * u) * Mathf.Exp(-u * 16f) * 0.7f;
                data[i] = Mathf.Clamp(v, -1f, 1f) * 0.9f;
            }
            var clip = AudioClip.Create("Heartbeat", data.Length, 1, rate, false);
            clip.SetData(data, 0);
            return clip;
        }

        // Red edges (called by SZGame while it draws the screen).
        public static void Draw()
        {
            if (_pulse < 0.01f || Event.current.type != EventType.Repaint) return;
            if (_edges == null)
            {
                const int n = 64;
                _edges = new Texture2D(n, n, TextureFormat.RGBA32, false) { wrapMode = TextureWrapMode.Clamp };
                for (int y = 0; y < n; y++)
                    for (int x = 0; x < n; x++)
                    {
                        float d = Vector2.Distance(new Vector2((x + 0.5f) / n, (y + 0.5f) / n), Vector2.one * 0.5f);
                        _edges.SetPixel(x, y, new Color(0.55f, 0f, 0.02f, Mathf.SmoothStep(0f, 1f, Mathf.InverseLerp(0.25f, 0.85f, d))));
                    }
                _edges.Apply();
            }
            var c = GUI.color;
            GUI.color = new Color(1f, 1f, 1f, _pulse);
            GUI.DrawTexture(new Rect(0, 0, Screen.width, Screen.height), _edges, ScaleMode.StretchToFill);
            GUI.color = c;
        }

        // ---------------------------------------------------------------- the scares

        // A sound somewhere around you (0 = ahead, 180 = behind).
        static void SoundAt(string sound, float meters, float angle, float volume)
        {
            var me = Me;
            if (me == null) return;
            var way = Quaternion.Euler(0f, me.transform.eulerAngles.y + angle, 0f) * Vector3.forward;
            SZAudio.PlayAt(sound, me.transform.position + Vector3.up * 1.2f + way * meters, volume, 30f);
        }

        IEnumerator Knocks()
        {
            float angle = Random.Range(100f, 260f);
            for (int set = 0; set < 2; set++)
            {
                for (int i = 0; i < 4; i++)
                {
                    SoundAt("door_pound", 9f, angle, 0.8f);
                    yield return new WaitForSeconds(0.45f);
                }
                yield return new WaitForSeconds(2.4f);
            }
        }

        IEnumerator Crash()
        {
            SoundAt("distant_clank", 14f, Random.Range(-180f, 180f), 1f);
            yield return new WaitForSeconds(1.6f);
            SoundAt("metal_creak", 10f, Random.Range(-180f, 180f), 0.9f);
        }

        // The lights around you stutter and die, then come back.
        IEnumerator LightsDie(SZPlayer me)
        {
            var lights = new List<Light>();
            foreach (var l in FindObjectsOfType<Light>())
                if (l.type == LightType.Point && l.enabled && l.GetComponentInParent<SZMonster>() == null
                    && Vector3.Distance(l.transform.position, me.transform.position) < 16f) lights.Add(l);
            if (lights.Count == 0) yield break;
            SoundAt("stinger", 4f, 0f, 0.4f);
            for (int k = 0; k < 5; k++)
            {
                foreach (var l in lights) if (l) l.enabled = k % 2 == 1;
                yield return new WaitForSeconds(Random.Range(0.06f, 0.18f));
            }
            yield return new WaitForSeconds(Random.Range(1.5f, 3f));
            foreach (var l in lights) if (l) l.enabled = true;
        }

        // A tall dark shape at the edge of your light.
        void ShowFigure(SZPlayer me)
        {
            if (_figure != null) return;
            var cam = me.Camera.transform;
            var way = cam.forward;
            way.y = 0f;
            way = Quaternion.Euler(0f, Random.Range(-35f, 35f), 0f) * way.normalized;
            float far = Random.Range(8f, 13f);
            if (Physics.Raycast(cam.position, way, far, ~0, QueryTriggerInteraction.Ignore)) return;  // a wall: next time
            if (!Physics.Raycast(cam.position + way * far, Vector3.down, out var floor, 3f, ~0, QueryTriggerInteraction.Ignore)) return;
            _figure = MakeFigure();
            _figure.transform.SetParent(transform);
            _figure.transform.SetPositionAndRotation(floor.point, Quaternion.LookRotation(-way));
            _figureAge = 0f;
            SoundAt("metal_creak", 7f, 0f, 0.5f);
        }

        void Figure(SZPlayer me)
        {
            if (_figure == null) return;
            _figureAge += Time.deltaTime;
            var to = _figure.transform.position + Vector3.up * 1.6f - me.Camera.transform.position;
            bool looking = _figureAge > 0.4f && Vector3.Angle(me.Camera.transform.forward, to) < 21f;
            if (!looking && _figureAge < 6f && !SZCutscene.Playing) return;
            Destroy(_figure);
            _figure = null;
            SoundAt("monster_breath", 1.2f, 180f, 0.8f);
        }

        // Thin body, small head tilted to one side, arms down past the knees, dim eyes.
        static GameObject MakeFigure()
        {
            var root = new GameObject("Figure");
            var black = SZGraphics.Lit(Color.black, 0f);
            var eyes = SZGraphics.Lit(Color.black, 0f, new Color(0.75f, 0.72f, 0.6f));
            Part(root, black, new Vector3(0f, 1.62f, 0f), 0.17f, 1f, 0f);
            Part(root, black, new Vector3(0.05f, 2.32f, 0f), 0.115f, 0.34f, 0f);
            foreach (float side in new[] { -1f, 1f })
            {
                Part(root, black, new Vector3(0.1f * side, 0.6f, 0f), 0.07f, 1.2f, 0f);
                Part(root, black, new Vector3(0.25f * side, 1.3f, 0f), 0.045f, 1.55f, 4f * side);
                Part(root, eyes, new Vector3(0.05f + 0.045f * side, 2.35f, 0.112f), 0.011f, 0.022f, 0f);
            }
            return root;
        }

        static void Part(GameObject root, Material mat, Vector3 at, float radius, float height, float tilt)
        {
            var part = GameObject.CreatePrimitive(PrimitiveType.Capsule);  // 2 tall, 0.5 radius
            DestroyImmediate(part.GetComponent<Collider>());
            part.transform.SetParent(root.transform, false);
            part.transform.localPosition = at;
            part.transform.localScale = new Vector3(radius * 2f, height * 0.5f, radius * 2f);
            part.transform.localRotation = Quaternion.Euler(0f, 0f, tilt);
            var r = part.GetComponent<Renderer>();
            r.sharedMaterial = mat;
            r.shadowCastingMode = UnityEngine.Rendering.ShadowCastingMode.Off;
        }
    }
}

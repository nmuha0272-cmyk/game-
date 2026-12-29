using System.Collections;
using System.Collections.Generic;
using UnityEngine;

// The Creep (model by andriichykrii): Chapter 1's monster. Shows the model
// and plays its own animations to match what the monster is doing.
//
// The model's files go in Assets/Resources/Creep. They are NOT in the public
// GitHub repo. If they're missing, the game shows the Long Man instead.
namespace Deepwell
{
    public class SZCreep : MonoBehaviour
    {
        const float HeadHeight = 2.36f;                // meters, standing
        const float WalkPace = 2.8f, CrawlPace = 2.6f; // m/s its feet move at normal speed

        Animation _anim;
        readonly Dictionary<string, string> _clips = new Dictionary<string, string>();
        Transform _head;
        string _playing;
        float _wakingFor;

        public Vector3 HeadPosition => _head != null ? _head.position : transform.position + Vector3.up * HeadHeight;

        // Null when the model's files aren't there (or didn't import right).
        public static SZCreep Create(Transform parent)
        {
            var prefab = Resources.Load<GameObject>("Creep/Creep");
            if (prefab == null) return null;
            var root = new GameObject("Creep");
            root.transform.SetParent(parent, false);
            var creep = root.AddComponent<SZCreep>();
            if (creep.Build(prefab)) return creep;
            Debug.LogWarning("Deepwell: the Creep model has no animations yet, so the Long Man is used. " +
                             "Use the menu Deepwell > Fix the Creep Import, then press Play again.");
            SZAssets.Remove(root);
            return null;
        }

        bool Build(GameObject prefab)
        {
            var model = Instantiate(prefab, transform);
            model.name = "Model";
            foreach (var col in model.GetComponentsInChildren<Collider>()) Destroy(col);
            _anim = model.GetComponentInChildren<Animation>();
            if (_anim == null) return false;
            _anim.playAutomatically = false;
            _anim.Stop();
            _anim.cullingType = AnimationCullingType.AlwaysAnimate;
            // "Creep|Walk1_Action" -> "Walk1"
            foreach (AnimationState s in _anim)
            {
                var name = s.name;
                int bar = name.LastIndexOf('|');
                if (bar >= 0) name = name.Substring(bar + 1);
                _clips[name.Replace("_Action", "")] = s.name;
            }
            if (!_clips.ContainsKey("Walk1") || !_clips.ContainsKey("Crouch")) return false;

            Fit(model.transform);
            var skin = Skin();
            foreach (var r in model.GetComponentsInChildren<Renderer>())
            {
                r.sharedMaterial = skin;
                if (r is SkinnedMeshRenderer smr) smr.updateWhenOffscreen = true;  // it moves far from its rest shape
            }
            Play("Idle1");
            return true;
        }

        // Stands the model up, turns it to face forward, and makes it the right
        // height, whatever way round and size Unity imported it.
        void Fit(Transform model)
        {
            _head = Find(model, "Head");
            var neck = Find(model, "Neck");
            var torso = Find(model, "Torso");
            var footL = Find(model, "Foot.L") ?? Find(model, "Foot_L");
            var footR = Find(model, "Foot.R") ?? Find(model, "Foot_R");
            if (_head == null || neck == null || torso == null || footL == null || footR == null) return;

            System.Func<Vector3> feet = () => transform.InverseTransformPoint((footL.position + footR.position) * 0.5f);
            var up = Axis(transform.InverseTransformPoint(torso.position) - feet());
            var ahead = transform.InverseTransformPoint(_head.position) - transform.InverseTransformPoint(neck.position);
            var forward = Axis(ahead - Vector3.Project(ahead, up));
            model.localRotation = Quaternion.Inverse(Quaternion.LookRotation(forward, up)) * model.localRotation;

            float tall = transform.InverseTransformPoint(_head.position).y - feet().y;
            // (The foot bone is 0.18 above the floor when the head is at 5.02.)
            const float footShare = 0.18f / (5.02f - 0.18f);
            if (tall > 0.00001f) model.localScale *= HeadHeight / (tall * (1f + footShare));
            tall = transform.InverseTransformPoint(_head.position).y - feet().y;
            var f = feet();
            model.localPosition -= new Vector3(f.x, f.y - tall * footShare, f.z);
        }

        // The closest straight direction (+x, -x, +y...), as the model leans a bit.
        static Vector3 Axis(Vector3 v)
        {
            float x = Mathf.Abs(v.x), y = Mathf.Abs(v.y), z = Mathf.Abs(v.z);
            if (x >= y && x >= z) return new Vector3(Mathf.Sign(v.x), 0f, 0f);
            if (y >= z) return new Vector3(0f, Mathf.Sign(v.y), 0f);
            return new Vector3(0f, 0f, Mathf.Sign(v.z));
        }

        static Transform Find(Transform root, string name)
        {
            foreach (var t in root.GetComponentsInChildren<Transform>(true))
                if (t.name == name) return t;
            return null;
        }

        static Material _skin;

        static Material Skin()
        {
            if (_skin != null) return _skin;
            _skin = SZGraphics.Lit(new Color(0.8f, 0.76f, 0.76f), 0.5f);
            _skin.mainTexture = HasColor ? Tex("creep_color") : Tex("creep_albedo");
            _skin.SetTexture("_BumpMap", Tex("creep_normal"));
            _skin.EnableKeyword("_NORMALMAP");
            _skin.SetTexture("_MetallicGlossMap", Tex("creep_smooth"));
            _skin.SetFloat("_GlossMapScale", 0.85f);
            _skin.EnableKeyword("_METALLICGLOSSMAP");
            _skin.SetTexture("_OcclusionMap", Tex("creep_ao"));
            _skin.SetTexture("_EmissionMap", Tex("creep_eyes"));  // only its eyes glow
            _skin.SetColor("_EmissionColor", new Color(1f, 0.1f, 0.04f) * 5f);
            _skin.EnableKeyword("_EMISSION");
            _skin.globalIlluminationFlags = MaterialGlobalIlluminationFlags.None;
            return _skin;
        }

        static bool HasColor => Tex("creep_color") != null;
        static Texture2D Tex(string name) => Resources.Load<Texture2D>("Creep/" + name);

        void Play(string clip, float speed = 1f, bool loop = true, float from = 0f, float blend = 0.25f)
        {
            if (!_clips.TryGetValue(clip, out var full)) return;
            var state = _anim[full];
            state.speed = speed;
            if (_playing == clip) return;
            _playing = clip;
            state.wrapMode = loop ? WrapMode.Loop : WrapMode.ClampForever;
            state.time = from;
            if (blend > 0f) _anim.CrossFade(full, blend);
            else _anim.Play(full);
        }

        // Every frame: the right animation for what it's doing and how fast (m/s).
        public void Show(SZMonster.State state, float speed, bool waking, bool pounding)
        {
            if (_anim == null) return;
            _wakingFor = waking ? _wakingFor + Time.deltaTime : 0f;
            bool moving = speed > 0.3f;
            if (state == SZMonster.State.Asleep)
            {
                if (!waking) Play("Sleep_loop");
                else if (_wakingFor < 1.5f) Play("Sleep_finish", 1.6f, loop: false, blend: 0.1f);
                else Play("Roar", 1f, loop: false, from: 1.2f);
                return;
            }
            if (pounding)
            {
                Play("Punch", 1.3f);
                return;
            }
            switch (state)
            {
                case SZMonster.State.Chase:  // on all fours
                    Play("Crouch", Mathf.Clamp(speed / CrawlPace, 0.8f, 3.2f), blend: 0.15f);
                    break;
                case SZMonster.State.Search:
                    if (moving) Play("Crouch", Mathf.Clamp(speed / CrawlPace, 0.4f, 2f));
                    else Play("Sniff");
                    break;
                case SZMonster.State.Investigate:
                    if (moving) Play("Walk2", Mathf.Clamp(speed / WalkPace, 0.4f, 2.2f));
                    else Play("Sniff");
                    break;
                case SZMonster.State.Stalk:  // looked at: it stops dead, in the middle of a step
                    Play("Walk1", moving ? Mathf.Clamp(speed / WalkPace, 0.4f, 2f) : 0f);
                    break;
                case SZMonster.State.Roar:
                    Play("Roar", 1f, loop: false, from: 1.3f, blend: 0.2f);
                    break;
                case SZMonster.State.Stunned:
                    Play("Damage", 1f, loop: false, blend: 0.1f);
                    break;
                default:
                    if (moving) Play("Walk1", Mathf.Clamp(speed / WalkPace, 0.4f, 2f));
                    else Play("Idle1");
                    break;
            }
        }

        // ---------------------------------------------------------------- the jump scare

        // It caught YOU: its open mouth comes at your face and bites.
        public static void JumpScare(Camera cam)
        {
            if (cam == null) return;
            var creep = Create(cam.transform);
            if (creep == null) return;
            creep.transform.localRotation = Quaternion.Euler(0f, 180f, 0f);  // face the camera
            creep.StartCoroutine(creep.Bite());
        }

        IEnumerator Bite()
        {
            Play("Bite", 1.25f, loop: false, from: 1.7f, blend: 0f);
            var glow = new GameObject("BiteLight").AddComponent<Light>();
            glow.transform.SetParent(transform.parent, false);
            glow.transform.localPosition = new Vector3(0.15f, -0.3f, 0.2f);
            glow.type = LightType.Point;
            glow.color = new Color(0.9f, 0.9f, 1f);
            glow.range = 3f;
            glow.intensity = 1.6f;
            SZAudio.Play2D("monster_screech", 1f);
            for (float t = 0f; t < 1.3f; t += Time.deltaTime)
            {
                float lunge = Mathf.Clamp01(t / 0.18f);
                float shake = 0.015f + 0.03f * Mathf.Clamp01((t - 0.2f) / 0.4f);
                // Keep its head right in front of the camera, whatever its body does.
                var head = transform.parent.InverseTransformPoint(HeadPosition) - transform.localPosition;
                transform.localPosition = new Vector3(Random.Range(-shake, shake), 0.12f + Random.Range(-shake, shake),
                    Mathf.Lerp(2.4f, 1.05f, lunge)) - head;
                yield return null;
            }
            Destroy(glow.gameObject);
            Destroy(gameObject);
        }
    }
}

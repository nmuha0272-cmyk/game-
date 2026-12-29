using System.Collections.Generic;
using UnityEngine;

// The Creep's jump scare, only on the caught player's screen (the same one as
// in the Godot game, creep_jump_scare.gd):
//   1. Everything goes black. A neck cracks. Two red eyes open in the dark.
//   2. A wet breath... the eyes tip sideways...
//   3. SLAM: the light snaps on and it's screaming in your face.
//   4. It bites down: claw marks, blood on the glass, black.
// It happens far below the map with its own camera, so walls can never be in
// the way and the player's own camera isn't touched.
namespace Deepwell
{
    public class SZCreepScare : MonoBehaviour
    {
        // When each part starts, in seconds. Two flashes only, far apart: fast
        // flickering can make people with photosensitive epilepsy ill.
        const float Eyes = 0.15f, Tilt = 0.55f, Slam = 0.95f, Hold = 1.13f, Bite = 2.05f, Black = 2.25f, End = 3.5f;

        SZCreep _creep;
        Camera _cam;
        Light _key, _under;
        float _time;
        Color _flash = Color.clear;
        readonly HashSet<string> _done = new HashSet<string>();
        Texture2D _white;
        readonly List<Rect> _splats = new List<Rect>();
        Texture2D[] _blood;

        public void Begin(SZCreep creep)
        {
            _creep = creep;
            transform.position = new Vector3(0f, -600f, 0f);
            transform.rotation = Quaternion.identity;
            creep.transform.localRotation = Quaternion.Euler(0f, 180f, 0f);  // face the camera

            var eye = new GameObject("ScareCamera");
            eye.transform.SetParent(transform, false);
            _cam = eye.AddComponent<Camera>();
            _cam.clearFlags = CameraClearFlags.SolidColor;
            _cam.backgroundColor = Color.black;
            _cam.nearClipPlane = 0.02f;
            _cam.farClipPlane = 8f;
            _cam.fieldOfView = 58f;
            _cam.depth = 50f;  // on top of the player's camera

            _key = MakeLight(new Vector3(0.3f, 0.26f, -0.2f), new Color(1f, 0.94f, 0.85f), 6f);
            _under = MakeLight(new Vector3(0f, -0.55f, -0.05f), new Color(1f, 0.25f, 0.15f), 3f);

            _white = Texture2D.whiteTexture;
            _blood = new[]
            {
                Resources.Load<Texture2D>("Textures/scare_blood_splat_a"),
                Resources.Load<Texture2D>("Textures/scare_blood_splat_b"),
                Resources.Load<Texture2D>("Textures/scare_blood_drip"),
            };
            Pose();
        }

        Light MakeLight(Vector3 at, Color color, float range)
        {
            var light = new GameObject("ScareLight").AddComponent<Light>();
            light.transform.SetParent(transform, false);
            light.transform.localPosition = at;
            light.type = LightType.Point;
            light.renderMode = LightRenderMode.ForcePixel;
            light.color = color;
            light.range = range;
            light.intensity = 0f;
            return light;
        }

        bool Once(string what, float when) => _time >= when && _done.Add(what);

        // After the animation has moved the bones, so the head stays put.
        void LateUpdate()
        {
            if (_creep == null) return;
            _time += Time.deltaTime;
            if (Once("crack", 0f)) SZAudio.Play2D("neck_crack", 0.8f);
            if (Once("breath", Eyes)) SZAudio.Play2D("monster_breath", 1f);
            if (Once("tilt", Tilt)) SZAudio.Play2D("neck_crack", 1f);
            if (Once("slam", Slam))
            {
                SZAudio.Play2D("creep_attack", 1f);
                _creep.Act("Roar", 1.6f, 1.25f);
                _flash = new Color(1f, 0.9f, 0.85f, 0.35f);
            }
            if (Once("hold", Hold)) _creep.Act("Roar", 0.22f, 1.25f);  // mouth as wide as it goes
            if (Once("bite", Bite))
            {
                SZAudio.Play2D("door_pound", 1f);
                SZAudio.Play2D("neck_crack", 1f);
                _creep.Act("Roar", 1f, 1.25f);
                _flash = new Color(0.75f, 0f, 0f, 0.8f);
                for (int i = 0; i < 7; i++)
                {
                    float size = Screen.height * Random.Range(0.35f, 0.8f);
                    _splats.Add(new Rect(Screen.width * Random.Range(-0.1f, 0.9f) - size * 0.25f,
                        Screen.height * Random.Range(-0.2f, 0.8f) - size * 0.25f, size, size));
                }
            }
            _flash.a = Mathf.Max(_flash.a - Time.deltaTime * 3f, 0f);
            Pose();
            if (_time >= End) Destroy(gameObject);
        }

        void Pose()
        {
            bool slammed = _time >= Slam;
            float since = Mathf.Max(_time - Slam, 0f);
            float tilt, strength = 0f;
            Vector3 at;
            if (!slammed)
            {
                // Far off and black, only its eyes. It creeps a little closer.
                at = new Vector3(0f, 0.1f, Mathf.Lerp(1.9f, 1.35f, _time / Slam));
                tilt = -28f * Mathf.SmoothStep(0f, 1f, (_time - Tilt) / 0.07f);
            }
            else
            {
                // It covers the distance in a tenth of a second, then keeps
                // pushing in until it has you.
                float rush = 1f - Mathf.Pow(1f - Mathf.Clamp01(since / 0.1f), 3f);
                float push = Mathf.Clamp01(since / (Bite - Slam));
                float bite = Mathf.Clamp01((_time - Bite) / 0.16f);
                at = new Vector3(0.04f, Mathf.Lerp(0.05f, -0.01f, push),
                    Mathf.Lerp(1.35f, Mathf.Lerp(0.9f, 0.76f, push), rush) - 0.16f * bite);
                tilt = Mathf.Lerp(-28f, 7f * Mathf.Sin(since * 13f), rush);
                strength = 0.012f + 0.04f * Mathf.Exp(-since * 5f) + 0.035f * bite;
            }
            var body = _creep.transform;
            body.localRotation = Quaternion.Euler(0f, 180f, 0f) * Quaternion.Euler(0f, 0f, tilt);
            // Keep its head in front of you, whatever the animation does.
            var head = transform.InverseTransformPoint(_creep.HeadPosition) - body.localPosition;
            body.localPosition = at - head + new Vector3(Random.Range(-strength, strength), Random.Range(-strength, strength), 0f);
            _cam.fieldOfView = slammed ? 58f + 26f * Mathf.Exp(-since * 7f) : 58f;
            _key.intensity = slammed ? 1.5f : 0f;
            _under.intensity = slammed ? 0.8f : 0f;
        }

        void OnGUI()
        {
            if (Event.current.type != EventType.Repaint) return;
            GUI.depth = -100;  // over the HUD
            var full = new Rect(0, 0, Screen.width, Screen.height);
            if (_time >= Bite)
            {
                for (int i = 0; i < _splats.Count; i++)
                {
                    var picture = _blood[i % _blood.Length];
                    if (picture == null) continue;
                    GUI.color = new Color(0.8f, 0.5f, 0.5f, 0.95f);
                    GUI.DrawTexture(_splats[i], picture);
                }
                Claws();
            }
            if (_flash.a > 0f) Fill(full, _flash);
            float black = _time >= Black ? 1f : 1f - Mathf.SmoothStep(0f, 1f, (_time - Eyes) / 0.25f);
            if (black > 0f) Fill(full, new Color(0f, 0f, 0f, black));
            GUI.color = Color.white;
        }

        void Fill(Rect r, Color c)
        {
            GUI.color = c;
            GUI.DrawTexture(r, _white);
        }

        // Four torn claw marks: thin, thick, thin, drawn in short slices.
        void Claws()
        {
            const int slices = 60;
            float w = Screen.width, h = Screen.height;
            for (int k = 0; k < 4; k++)
                for (int i = 0; i < slices; i++)
                {
                    float along = i / (float)slices;
                    float x = Mathf.Lerp(w * (0.2f + k * 0.17f), w * (0.02f + k * 0.19f), along) + Mathf.Sin(along * 3f) * w * 0.03f;
                    float torn = 0.7f + 0.5f * Mathf.PerlinNoise(k * 7.3f, i * 0.35f);
                    float wide = h * 0.022f * Mathf.Sin(along * Mathf.PI) * torn;
                    var y = h * along;
                    Fill(new Rect(x - wide * 1.7f, y, wide * 3.4f, h / slices + 1f), new Color(0.3f, 0f, 0f, 0.75f));
                    Fill(new Rect(x - wide, y, wide * 2f, h / slices + 1f), new Color(0.04f, 0f, 0f, 1f));
                }
        }
    }
}

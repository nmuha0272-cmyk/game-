using UnityEngine;

// Ward Zero, the old hospital wing: the wheelchair that is somewhere else when
// you look again, and bed 7's heart monitor. The same as the Godot version's
// scripts/environment/ward_zero.gd. (The rooms themselves are in the level model.)
namespace Deepwell
{
    public class SZWardZero : MonoBehaviour
    {
        // Where the chair stands (in the ward's own space), and which way it's turned.
        static readonly Vector3[] Stops = { new Vector3(0.55f, 0f, -24.6f), new Vector3(-0.55f, 0f, -20.05f), new Vector3(-0.25f, 0f, -13.2f) };
        static readonly float[] Turns = { -12f, -90f, -2f };

        Transform _chair;
        AudioSource _squeak, _beep;
        int _stop;
        float _wardTime, _beepWait = 1f;

        public static void Create(SZLevelData data, Transform parent)
        {
            if (data.ward == null || data.ward.p == null || data.ward.p.Length != 3) return;
            var go = new GameObject("WardZero");
            go.transform.SetParent(parent, false);
            go.transform.SetPositionAndRotation(SZLevelData.V(data.ward.p), SZLevelData.Q(data.ward.r));
            var ward = go.AddComponent<SZWardZero>();
            ward._chair = new GameObject("Wheelchair").transform;
            ward._chair.SetParent(go.transform, false);
            ward.Put(0);
            // The chair's parts come out of the level model at its first stop.
            foreach (var part in SZLevelBuilder.ChairParts) part.SetParent(ward._chair, true);
            ward._squeak = SZAudio.Attach(ward._chair.gameObject, "wheel_squeak", 0.9f, 22f);
            var monitor = new GameObject("HeartMonitor");
            monitor.transform.SetParent(go.transform, false);
            monitor.transform.localPosition = new Vector3(-7.4f, 1.25f, -23.9f);
            ward._beep = SZAudio.Attach(monitor, "heart_beep", 0.5f, 14f);
        }

        void Put(int stop)
        {
            _stop = stop;
            _chair.localPosition = Stops[stop];
            _chair.localRotation = Quaternion.Euler(0f, Turns[stop], 0f);
        }

        // Can the person at this computer see this spot (or could, if they had light)?
        bool Watched(Camera cam, Vector3 spot)
        {
            var box = new Bounds(transform.TransformPoint(spot + Vector3.up * 0.6f), Vector3.one * 0.9f);
            return GeometryUtility.TestPlanesAABB(GeometryUtility.CalculateFrustumPlanes(cam), box);
        }

        void Update()
        {
            // The monitor has been flat for years. Once the chair has moved, it isn't.
            if (_stop > 0)
            {
                _beepWait -= Time.deltaTime;
                if (_beepWait <= 0f)
                {
                    _beep.Play();
                    _beepWait = 1f;
                }
            }
            if (_stop == 2) return;
            var cam = Camera.main;
            if (cam == null) return;
            Vector3 at = transform.InverseTransformPoint(cam.transform.position);
            if (Mathf.Abs(at.y) > 4.5f) return;
            int next = -1;
            if (_stop == 0)
            {
                if (at.x < -3.2f && at.x > -8.2f && at.z > -26f && at.z < -18f) _wardTime += Time.deltaTime;
                if (_wardTime > 4f) next = 1;
            }
            else if (Mathf.Abs(at.x) < 1.4f && at.z > -8.2f && at.z < -1f)
            {
                next = 2;
            }
            if (next < 0 || Watched(cam, _chair.localPosition) || Watched(cam, Stops[next])) return;
            Put(next);
            _squeak.Play();
        }
    }
}

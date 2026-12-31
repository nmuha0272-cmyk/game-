using UnityEngine;

// The night outside is gray and misty; indoors and underground
// the air is darker. Walking through the front door slides from one to the other.
// (The same as the Godot version's scripts/environment/outside_look.gd.)
namespace Deepwell
{
    public class SZOutsideLook : MonoBehaviour
    {
        EnvironmentData _in, _out;
        float _mix = -1f, _lastY;

        public void Set(EnvironmentData inside, EnvironmentData outside)
        {
            _in = inside;
            _out = outside;
        }

        // Positions are Unity's: x is the other way round from Godot.
        static bool IsOutside(Vector3 at)
        {
            if (at.y < -0.6f) return false;
            if (at.y > 3.6f) return true;
            bool station = Mathf.Abs(at.x) < 10.2f && at.z > -16.2f && at.z < 0.2f;
            bool infirmary = at.x < 18.3f && at.x > 9.8f && at.z > -12.3f && at.z < -1.7f;
            bool stairs = at.x < -7.7f && at.x > -10.3f && at.z > -22.7f && at.z < -15.8f;
            return !(station || infirmary || stairs);
        }

        void LateUpdate()
        {
            var cam = Camera.main;
            if (cam == null || _in == null) return;
            Vector3 at = cam.transform.position;
            float goal = IsOutside(at) ? 1f : 0f;
            bool jumped = _mix < 0f || Mathf.Abs(at.y - _lastY) > 3f;  // a cutscene or a checkpoint
            _lastY = at.y;
            float next = jumped ? goal : Mathf.MoveTowards(_mix, goal, Time.deltaTime * 0.9f);
            if (Mathf.Approximately(next, _mix)) return;
            _mix = next;
            Show(_in, _out, _mix);
        }

        public static void Show(EnvironmentData a, EnvironmentData b, float k)
        {
            // A little cold light from above, almost none from below: shapes read
            // in the dark without the flat "grey fog" look.
            var ambient = Color.Lerp(SZLevelData.C(a.ambient) * Mathf.Max(a.ambient_energy, 0.05f), SZLevelData.C(b.ambient) * Mathf.Max(b.ambient_energy, 0.05f), k);
            RenderSettings.ambientSkyColor = ambient * 1.4f + new Color(0.006f, 0.008f, 0.014f);
            RenderSettings.ambientEquatorColor = ambient * 0.8f;
            RenderSettings.ambientGroundColor = ambient * 0.25f;
            RenderSettings.fogDensity = Mathf.Lerp(Mathf.Clamp(a.fog_density * 2.5f, 0.005f, 0.08f), Mathf.Clamp(b.fog_density * 0.7f, 0.005f, 0.08f), k);
            RenderSettings.fogColor = Color.Lerp(SZLevelData.C(a.fog_color) * 0.08f, SZLevelData.C(b.fog_color) * 0.22f, k);
            var cam = Camera.main;  // the sky is as blue as the fog
            if (cam != null) cam.backgroundColor = Color.Lerp(Color.black, SZLevelData.C(b.fog_color) * 0.14f, k);
        }
    }
}

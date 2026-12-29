using System;
using System.Collections.Generic;
using UnityEngine;

// Asset slots: the places where a downloaded asset (from the Unity Asset
// Store, for example a pistol or a medkit) replaces the game's simple
// placeholder shape. Each slot holds one prefab or model.
//
// You don't have to do anything: when an asset is imported, the editor
// script (Editor/SZAssetSlotsEditor.cs) looks at its name ("Glock",
// "Medkit", "Flashlight"...) and puts it in the matching empty slot. You can
// also open Deepwell > Asset Slots to drag something in yourself, turn it,
// or clear a slot. Empty slots keep the placeholder.
//
// The slots are saved in Assets/Resources/SZAssetSlots.asset.
namespace Deepwell
{
    [CreateAssetMenu(menuName = "Deepwell/Asset Slots")]
    public class SZAssetSlots : ScriptableObject
    {
        [Serializable]
        public class Slot
        {
            public string id;
            public GameObject prefab;
            public Vector3 rotation;       // turn the model if it faces the wrong way
            public float sizeMultiplier = 1f;
            public bool manual;            // you picked it yourself (never replaced automatically)
        }

        public List<Slot> slots = new List<Slot>();

        // Every slot the game uses: id, what it is, how big it should be (meters,
        // its longest side), and words that find a matching asset by name.
        public static readonly SlotInfo[] Info =
        {
            new SlotInfo("pistol", "Pistol (held, in the trunk, and on the floor)", 0.22f, "pistol", "handgun", "glock", "beretta", "m1911", "1911", "colt", "9mm", "usp", "p226", "sidearm", " 92 ", " 93r "),
            new SlotInfo("revolver", "Revolver", 0.3f, "revolver", "magnum", "wesson", "python", " 357 ", " 38 "),
            new SlotInfo("shotgun", "Shotgun", 1.0f, "shotgun", "remington", "pump action"),
            new SlotInfo("smg", "Submachine gun", 0.6f, "smg", "mp5", "mp7", "uzi", "submachine", "m1a1"),
            new SlotInfo("rifle", "Rifle", 1.0f, "rifle", "ak47", "ak 47", "akm", "m4a1", "m16", "ar15", "mcx", "sniper", "carbine"),
            new SlotInfo("flashlight", "Flashlight (in your hand)", 0.25f, "flashlight", "torch light", "torchlight"),
            new SlotInfo("battery", "Battery", 0.09f, "battery", "batteries", "aa cell"),
            new SlotInfo("flare", "Flare", 0.22f, "flare", "road flare"),
            new SlotInfo("medkit", "Medkit", 0.32f, "medkit", "med kit", "first aid", "firstaid", "health kit", "healthkit"),
            new SlotInfo("keycard", "Keycard", 0.09f, "keycard", "key card", "access card", "id card", "security card", "plastic card"),
            new SlotInfo("fuse", "Fuse", 0.1f, "fuse"),
            new SlotInfo("crowbar", "Crowbar", 0.7f, "crowbar", "pry bar", "prybar"),
            new SlotInfo("gas_mask", "Gas mask", 0.3f, "gas mask", "gasmask", "respirator"),
            new SlotInfo("walkie", "Walkie-talkie", 0.22f, "walkie", "talkie", "handheld radio", "two way radio"),
            new SlotInfo("reel_tape", "Reel tape", 0.18f, "reel tape", "tape reel", "cassette", "audio tape"),
            new SlotInfo("ammo", "Ammo box", 0.14f, "ammo", "ammu", "ammunition", "bullets", "cartridge"),
            new SlotInfo("backpack", "Backpack", 0.5f, "backpack", "rucksack"),
            new SlotInfo("pouch", "Pouch", 0.22f, "pouch"),
            new SlotInfo("fuel_can", "Fuel can", 0.45f, "fuel can", "jerry can", "jerrycan", "gas can", "petrol can"),
            new SlotInfo("car_battery", "Car battery", 0.35f, "car battery"),
            new SlotInfo("note", "Notes and files", 0.3f, "note", "paper", "document", "letter", "folder", "clipboard"),
            new SlotInfo("car", "The team's car (home screen and at the station)", 4.8f, "car", "sedan", "vehicle", "suv", "pickup truck", "station wagon"),
            new SlotInfo("keypad", "Keypads", 0.26f, "keypad", "key pad", "code lock", "numpad", "pin pad"),
            new SlotInfo("control_panel", "Control panels (puzzle terminals)", 0.5f, "control panel"),
            new SlotInfo("locker", "Lockers you hide in", 2.15f, "locker", "metal cabinet", "wardrobe"),
            new SlotInfo("desk", "Desks", 1.6f, "desk", "office table", "work table", "writing table"),
            new SlotInfo("computer", "Computers, monitors and the terminal", 0.5f, "computer", "monitor", "crt", "desktop pc", "pc", "terminal"),
            new SlotInfo("door", "Doors (2 m x 3 m)", 3.0f, "door"),
            new SlotInfo("long_man", "The Long Man (monster)", 2.9f, "long man", "longman", "slender", "creature", "monster"),
            new SlotInfo("robot_kyle", "Robot Kyle character controller", 2.9f, "robot kyle", "kyle", "first person controller", "third person controller", "fps", "tps"),
            new SlotInfo("human_motions", "Human Basic Motions", 0f, "human motions", "basic motions", "animations"),
            new SlotInfo("survival_props", "Survival Props Pack", 0f, "survival props", "props", "items"),
            new SlotInfo("retro_horror_items", "Retro PSX Horror Items", 0f, "retro horror", "psx items", "puzzle items"),
            new SlotInfo("crowbar_asset", "Crowbar", 0.7f, "crowbar", "pry bar", "prybar"),
            // Puzzle items in the station (keypad/keycard come first, so "key" alone means this key).
            new SlotInfo("floppy_disk", "Floppy disk (puzzle item)", 0.09f, "floppy", "floppy disk", "diskette", "disk", "disc"),
            new SlotInfo("brass_key", "Brass key (the janitor's closet)", 0.07f, "brass key", "old key", "door key", "skeleton key", "key"),
            // Blood and body parts (the director's office). Blood pools lie flat on the floor;
            // wall splatter stands up on the wall (if yours lies flat, set its Rotation to 90 0 0).
            new SlotInfo("bloodpool", "Blood pool / puddle (floor)", 0.9f, "blood pool", "pool of blood", "blood puddle", "puddle", "blood floor"),
            new SlotInfo("bloodsplat", "Blood splatter (wall)", 0.7f, "blood splatter", "blood splat", "splatter", "splat", "blood decal", "blood wall", "blood"),
            new SlotInfo("handprint", "Bloody handprints", 0.2f, "handprint", "hand print", "bloody hand"),
            new SlotInfo("severedarm", "Severed arm (holds the brass key)", 0.65f, "severed arm", "cut arm", "arm", "severed hand", "body part", "bodypart", "gore"),
            new SlotInfo("severedleg", "Severed leg", 0.9f, "severed leg", "cut leg", "leg"),
            new SlotInfo("eli", "Eli (rigged model with animations)", 1.78f, "eli"),
            new SlotInfo("cole", "Cole (rigged model with animations)", 1.9f, "cole", "frank"),
            new SlotInfo("nora", "Nora (rigged model with animations)", 1.68f, "nora", "journalist"),
            new SlotInfo("walter", "Walter (rigged model with animations)", 1.75f, "walter", "engineer"),
        };

        public class SlotInfo
        {
            public readonly string id, label;
            public readonly float size;
            public readonly string[] words;

            public SlotInfo(string id, string label, float size, params string[] words)
            {
                this.id = id;
                this.label = label;
                this.size = size;
                this.words = words;
            }
        }

        public Slot Find(string id) => slots.Find(s => s.id == id);
    }

    // What the game calls: "is there a downloaded asset for this?"
    public static class SZAssets
    {
        static SZAssetSlots _slots;
        static bool _loaded;

        static SZAssetSlots Slots
        {
            get
            {
                if (!_loaded)
                {
                    _loaded = true;
                    _slots = Resources.Load<SZAssetSlots>("SZAssetSlots");
                }
                return _slots;
            }
        }

        // Which slot an item uses (weapon_pistol -> pistol, keycard_red -> keycard...).
        public static string SlotForItem(string itemId)
        {
            if (itemId.StartsWith("weapon_"))
            {
                var gun = itemId.Substring(7);
                if (gun == "suppressed_9mm" || gun == "tranq" || gun == "flare_gun") return "pistol";
                return gun;
            }
            if (itemId.StartsWith("ammo_")) return "ammo";
            if (itemId.StartsWith("keycard")) return "keycard";
            return itemId;
        }

        // An Asset Slot, or a model of our own, can stand in for this level object.
        public static bool CanReplace(string id) => Has(id) || OwnModel(id) != null;

        public static bool Has(string id)
        {
            var slot = Slots != null ? Slots.Find(id) : null;
            return slot != null && slot.prefab != null;
        }

        // The team's real car (Resources/Car/car.glb, private: not on GitHub). Used
        // for the one parked at the gate. The home screen keeps its box car, whose
        // seats fit the people, unless you put a car in the Asset Slots yourself.
        static GameObject OwnModel(string id) => id == "car" ? Resources.Load<GameObject>("Car/car") : null;

        // The game's own small item models (Resources/ItemPack, real size, lying flat).
        public static GameObject SpawnPack(string itemId, Transform parent)
        {
            var prefab = Resources.Load<GameObject>("ItemPack/" + itemId);
            if (prefab == null) return null;
            var go = UnityEngine.Object.Instantiate(prefab, parent);
            go.name = "Pack " + itemId;
            SZGraphics.NotSoShiny(go, 0.3f, 0.6f);
            foreach (var col in go.GetComponentsInChildren<Collider>()) Remove(col);
            var renderers = go.GetComponentsInChildren<Renderer>();
            if (renderers.Length == 0) return go;
            var bounds = renderers[0].bounds;
            foreach (var r in renderers) bounds.Encapsulate(r.bounds);
            go.transform.position += parent.position - new Vector3(bounds.center.x, bounds.min.y, bounds.center.z);
            return go;
        }

        // Puts the asset in this slot under parent, fitted to the slot's size
        // (longest side), or returns null so the caller makes its placeholder.
        // onGround: its bottom sits at the parent; otherwise it's centered.
        public static GameObject Spawn(string id, Transform parent, bool onGround, float size = -1f)
        {
            // A downloaded asset that breaks (missing scripts, made for another
            // renderer...) never stops the game: it's skipped, and the stand-in is used.
            try
            {
                return SpawnAsset(id, parent, onGround, size);
            }
            catch (Exception e)
            {
                Debug.LogWarning("Deepwell: the asset in the " + id.ToUpper() + " slot didn't work, so the stand-in is used instead. (" + e.Message + ")");
                return null;
            }
        }

        static GameObject SpawnAsset(string id, Transform parent, bool onGround, float size)
        {
            var slot = Slots != null ? Slots.Find(id) : null;
            if (slot == null || slot.prefab == null) return null;
            var info = Array.Find(SZAssetSlots.Info, i => i.id == id);
            if (size <= 0f) size = info != null ? info.size : 0.3f;
            size *= Mathf.Max(slot.sizeMultiplier, 0.01f);

            // Made inside a switched-off holder, so the asset's own scripts (car
            // controllers, demo cameras...) never start; then switched off for good.
            var holder = new GameObject("Holder");
            holder.SetActive(false);
            var go = UnityEngine.Object.Instantiate(slot.prefab, holder.transform);
            MakeQuiet(go);
            go.transform.SetParent(parent, false);
            Remove(holder);
            go.name = "Asset " + id;
            go.transform.localPosition = Vector3.zero;
            go.transform.localRotation = Quaternion.Euler(slot.rotation);
            // Models made in other programs often come in lying on their side.
            // Unless you set a Rotation yourself, turn it the way this slot needs.
            if (slot.rotation == Vector3.zero) go.transform.localRotation = Quaternion.Euler(Upright(id, go));
            go.transform.localScale = Vector3.one;
            SZGraphics.FixPink(go);        // HDRP/URP assets would be pink
            SZGraphics.NotSoShiny(go);     // PBR packs would look like silver chrome

            var renderers = go.GetComponentsInChildren<Renderer>();
            if (renderers.Length == 0) return go;
            var bounds = renderers[0].bounds;
            foreach (var r in renderers) bounds.Encapsulate(r.bounds);
            float longest = Mathf.Max(bounds.size.x, bounds.size.y, bounds.size.z);
            if (longest > 0.0001f) go.transform.localScale = Vector3.one * (size / longest);
            // Move it so it's centered on the parent (or standing on it).
            bounds = renderers[0].bounds;
            foreach (var r in renderers) bounds.Encapsulate(r.bounds);
            var anchor = onGround ? new Vector3(bounds.center.x, bounds.min.y, bounds.center.z) : bounds.center;
            go.transform.position += parent.position - anchor;
            return go;
        }

        // Destroy that also works in the editor (the level preview), not only in the game.
        public static void Remove(UnityEngine.Object thing)
        {
            if (thing == null) return;
            if (Application.isPlaying) UnityEngine.Object.Destroy(thing);
            else UnityEngine.Object.DestroyImmediate(thing);
        }

        enum Shape { Any, Tall, Flat, Wall, Long }

        // How each kind of thing should stand: tall (up), flat (on the floor),
        // on a wall (thin toward you), or long (pointing forward).
        static Shape ShapeOf(string id)
        {
            switch (id)
            {
                case "locker": case "door": case "long_man": case "eli": case "cole": case "nora": case "walter": case "robot_kyle":
                case "fuel_can": case "flashlight_stand":
                    return Shape.Tall;
                case "bloodpool": case "floppy_disk": case "keycard": case "note": case "reel_tape":
                    return Shape.Flat;
                case "bloodsplat": case "handprint": case "keypad": case "control_panel":
                    return Shape.Wall;
                case "pistol": case "revolver": case "shotgun": case "smg": case "rifle": case "crowbar": case "crowbar_asset":
                case "flashlight": case "severedarm": case "severedleg": case "brass_key": case "car":
                    return Shape.Long;
                default:
                    return Shape.Any;
            }
        }

        // The turn (degrees) that makes the model stand the way its slot needs.
        static Vector3 Upright(string id, GameObject go)
        {
            var shape = ShapeOf(id);
            if (shape == Shape.Any) return Vector3.zero;
            // The model's size along its own x, y, z.
            var toLocal = go.transform.worldToLocalMatrix;
            var min = Vector3.one * float.MaxValue;
            var max = Vector3.one * float.MinValue;
            foreach (var r in go.GetComponentsInChildren<Renderer>(true))
            {
                Mesh mesh = r is SkinnedMeshRenderer skin ? skin.sharedMesh : r.GetComponent<MeshFilter>()?.sharedMesh;
                if (mesh == null) continue;
                var b = mesh.bounds;
                var m = toLocal * r.transform.localToWorldMatrix;
                for (int c = 0; c < 8; c++)
                {
                    var corner = b.center + Vector3.Scale(b.extents, new Vector3((c & 1) == 0 ? -1 : 1, (c & 2) == 0 ? -1 : 1, (c & 4) == 0 ? -1 : 1));
                    var p = m.MultiplyPoint3x4(corner);
                    min = Vector3.Min(min, p);
                    max = Vector3.Max(max, p);
                }
            }
            if (min.x > max.x) return Vector3.zero;
            var s = max - min;
            switch (shape)
            {
                case Shape.Tall:  // tallest side should go up
                    if (s.z > s.y && s.z >= s.x) return new Vector3(-90f, 0f, 0f);
                    if (s.x > s.y && s.x > s.z) return new Vector3(0f, 0f, 90f);
                    break;
                case Shape.Flat:  // thinnest side should go up
                    if (s.z < s.y && s.z <= s.x) return new Vector3(-90f, 0f, 0f);
                    if (s.x < s.y && s.x < s.z) return new Vector3(0f, 0f, 90f);
                    break;
                case Shape.Wall:  // thinnest side should face out of the wall
                    if (s.y < s.z && s.y <= s.x) return new Vector3(90f, 0f, 0f);
                    if (s.x < s.z && s.x < s.y) return new Vector3(0f, 90f, 0f);
                    break;
                case Shape.Long:  // longest side should point forward
                    if (s.y > s.z && s.y >= s.x) return new Vector3(90f, 0f, 0f);
                    if (s.x > s.z && s.x > s.y) return new Vector3(0f, 90f, 0f);
                    break;
            }
            return Vector3.zero;
        }

        // Swap a downloaded asset in for a level object (a desk, a computer, the
        // car): sitting where it stood, as big as it was. Null if the slot is empty.
        public static GameObject Replace(string id, Bounds where, Quaternion facing, Transform parent)
        {
            bool own = !Has(id);
            if (own && OwnModel(id) == null) return null;
            var anchor = new GameObject("Replaced " + id).transform;
            anchor.SetParent(parent, false);
            anchor.SetPositionAndRotation(new Vector3(where.center.x, where.min.y, where.center.z), facing);
            if (own)
            {
                var car = UnityEngine.Object.Instantiate(OwnModel(id), anchor);  // real size, standing on the ground
                SZGraphics.NotSoShiny(car, 0.4f, 0.7f);
                return car;
            }
            return Spawn(id, anchor, onGround: true, size: Mathf.Max(where.size.x, where.size.y, where.size.z));
        }

        // Store assets often come with their own scripts, physics and cameras.
        // Here they're only for looks, so those are switched off.
        static void MakeQuiet(GameObject go)
        {
            // Removed right away while it's still switched off (scripts first: some need the others).
            Remove<MonoBehaviour>(go);
            Remove<Joint>(go);
            Remove<Collider>(go);
            Remove<Rigidbody>(go);
            Remove<Camera>(go);
            Remove<AudioListener>(go);
        }

        static void Remove<T>(GameObject go) where T : Component
        {
            var list = go.GetComponentsInChildren<T>(true);
            for (int i = list.Length - 1; i >= 0; i--)
                if (list[i] != null) UnityEngine.Object.DestroyImmediate(list[i]);
        }
    }
}

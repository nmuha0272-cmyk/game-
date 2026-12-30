using System.Collections;
using System.Collections.Generic;
using UnityEngine;

// What the team says to each other on the way through Chapter 1 (the same
// talks as scripts/chapters/narrative_trigger.gd in Godot). It's about Ethan,
// Eli's older twin, who went in three weeks ago. One line at a time, each long
// enough to read. Every player's computer plays it for itself.
namespace Deepwell
{
    public class SZStory : MonoBehaviour
    {
        public string Speaker { get; private set; }
        public string Line { get; private set; }

        class Said
        {
            public readonly string who, text;
            public readonly float seconds;
            public Said(string who, string text, float seconds) { this.who = who; this.text = text; this.seconds = seconds; }
        }

        static readonly Said[] Porch =
        {
            new Said("COLE", "Stay close, all of you. This place takes things from people.", 4.5f),
            new Said("ELI", "It already took Ethan.", 3.5f),
            new Said("COLE", "Then we take him back.", 3.5f),
        };
        static readonly Said[] Stairwell =
        {
            new Said("COLE", "Flashlights drain faster down here. Watch your battery, kid.", 4.5f),
            new Said("ELI", "There's chalk on the wall. An E... that's how Ethan signs everything.", 5f),
            new Said("ELI", "And a number next to it. He's leaving me a trail.", 4.5f),
            new Said("COLE", "Then remember every number you see.", 4f),
        };
        static readonly Said[] Dorm =
        {
            new Said("ELI", "AHH! My leg - something's got my leg!", 3f),
            new Said("COLE", "It's bed wire. Hold still... got it. Can you walk?", 4f),
            new Said("ELI", "I can walk. Look at the wire. Somebody set this up to catch something.", 5f),
            new Said("ELI", "Ethan. He was hiding in here.", 4f),
        };
        static readonly Said[] Elevator =
        {
            new Said("ELI", "Cole. That thing back there... it looked right at me. Like it knew me.", 5f),
            new Said("COLE", "It's been down here a long time. Don't look at it for long.", 4.5f),
            new Said("COLE", "Eli. I saw your name in the personnel files. Yours and Ethan's.", 5f),
            new Said("ELI", "We were five when this place closed. Why would they have a file on us?", 5f),
            new Said("NORA", "There's a stamp on it. VIGIL. My informant said they never stopped watching.", 5f),
            new Said("ELI", "So they knew Ethan was coming. And they let him walk right in.", 5f),
        };
        static readonly Said[] Lab =
        {
            new Said("ELI", "You used to work here. You knew what was down here when Ethan went missing.", 5f),
            new Said("COLE", "I knew. I should have told you the day he left.", 4.5f),
            new Said("ELI", "Why didn't you?", 3f),
            new Said("COLE", "Because you'd have come alone. Just like he did.", 4.5f),
            new Said("COLE", "I'm not losing both of you. We go down, we get your brother, we go home.", 5.5f),
        };

        static readonly Vector3 PorchSpot = new Vector3(-2.5f, 0.5f, 4.5f);

        readonly Queue<Said[]> _waiting = new Queue<Said[]>();
        bool _porchDone, _talking;

        void Update()
        {
            var world = SZWorld.Instance;
            if (world == null || world.Local == null || SZCutscene.Playing) return;
            if (!_porchDone && Vector3.Distance(world.Local.transform.position, PorchSpot) < 6f)
            {
                _porchDone = true;
                if (world.TeamCheckpoint <= 1) _waiting.Enqueue(Porch);
            }
            if (!_talking && _waiting.Count > 0) StartCoroutine(Talk(_waiting.Dequeue()));
        }

        // The team got to a new checkpoint.
        public void Reached(int checkpoint)
        {
            switch (checkpoint)
            {
                case 2:
                    _waiting.Enqueue(Stairwell);
                    break;
                case 4:
                    _waiting.Enqueue(Dorm);
                    // Eli can hardly move for a few seconds. It always comes free by itself.
                    var me = SZWorld.Instance.Local;
                    if (me && me.Character == SZCharacter.Eli) me.SlowUntil = Time.time + 5f;
                    break;
                case 5:
                    _waiting.Enqueue(Elevator);
                    break;
                case 6:
                    _waiting.Enqueue(Lab);
                    break;
            }
        }

        IEnumerator Talk(Said[] lines)
        {
            _talking = true;
            foreach (var line in lines)
            {
                Speaker = line.who;
                Line = line.text;
                yield return new WaitForSeconds(line.seconds);
                Line = null;
                yield return new WaitForSeconds(0.3f);
            }
            _talking = false;
        }
    }
}

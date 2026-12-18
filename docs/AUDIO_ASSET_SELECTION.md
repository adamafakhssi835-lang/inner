# Asset selection

Selection here means **technical** selection: which files are usable at all, and
which are the only ones of their group that could be. It is not a claim that the
content is right for the scene.

## Selected for integration (4 files)

| Original | Used as | Why selected | Auditioned? |
|---|---|---|---|
| `ElevenLabs_…Old Victorian h_2026-12-18T14-44-09.mp3` | `ambience/main_hall.ogg` | highest-level take of its prompt (-35.9 peak, -52.4 RMS); all four takes measured comparable | **NO** |
| `ElevenLabs_…Inside a large _2026-12-18T14-52-22 (2).mp3` | `ambience/photo_study.ogg` | loudest and most low-weighted take (-26.1 peak) | **NO** |
| `ElevenLabs_…A small Victori_2026-12-18T14-55-06.mp3` | `ambience/family_room.ogg` | -13.2 peak, the only group needing no meaningful gain | **NO** |
| `ElevenLabs_…A narrow concea_2026-12-18T14-55-07.mp3` | `ambience/room17.ogg` | least-dead take of a very quiet prompt | **NO** |

## Rejected on measurement (no listening required)

| Group | Files | Reason |
|---|---|---|
| `An old Victoria` | 4 | 3 silent end to end, 1 at -31 dBFS |
| `New sfx node` | 20 | 6 files at or within 1.3 dB of full scale |
| `A_realistic_analog_d_` | 4 | -35 to -43 dBFS peak |
| Duplicate ambience takes | 16 | same prompts as the four used; no purpose served |

## Undecided — requires listening

Everything else: 16 groups, 84 files. Includes the camera-like mechanical set
(sequence / vintage / manual / highly-realistic-C), the human-presence set
(isolated / natural subtle / distant), and the structural set (old wood, old
metal, concealed). These are the most promising unused material in the project
and the least decidable without ears.

**Provisional mapping warning:** the ElevenLabs filenames are truncated at 19-40
characters, so the room assignment was inferred from the visible words. It is one
edit in `ROOM_BEDS` to change, and it has never been checked by listening.

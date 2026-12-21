# SpennyWars

SpennyWars is a top-down arcade game made with Godot and GDScript, featuring an original futuristic 80s-inspired synthwave soundtrack with punchier drums and event sound effects. Search a large tiled city map for the bank, collect £1,000, and then find the helicopter extraction point while adult Jammy variants pursue Spenny. Both objective locations are randomized away from the starting point each run. Fire small, stylized bullets to send Jammys away in a brief, non-graphic sparkle dissolve and earn XP toward player levels. Synthesized sounds play for firing, Jammy hits and dissolves, collecting cash, taking damage, leveling up, extraction, and defeat. All visuals are drawn in code, and all audio is synthesized for the game; no external art or audio assets or C# tooling are required.

## Requirements

- Godot 4.8 or later (standard GDScript build; .NET/Mono is not needed)

## Run the game

1. Open `project.godot` in the Godot editor.
2. Press **F6** to run the game, or **F5** to run the main scene.

Godot is the game editor and runner for this project; Visual Studio is not needed.

## Level objective and experience

The 3,200 × 2,200 map scrolls to follow Spenny. Find the randomly placed white bank, reach the control panel outside, and hold **E** to disable the entrance lasers before collecting its three separate money bags worth £333, £333, and £334. Then search for the helicopter at the distant extraction point and hold **E** to finish the level. On completion, the music stops for a short celebratory jingle and Jammy warns that he wants even more cuddles. Neither objective is marked by a route; both spawn at least 800 map units from Spenny's starting position and at least 1,200 units from each other. Successfully extracting completes the current game level; the cash is added to Spenny's wallet and remains available across later levels and retries during the play session. Unextracted cash is lost if Spenny runs out of health. Choose **Next level** to continue with Spenny's XP, health, and wallet intact. Jammys start at 105 movement speed and gain 5 more speed with each campaign level, while gaining 0.1 health per campaign level. Each campaign level adds a puddle and spike trap, up to 24 extra of each. Jammys can arrive from the map edges, burst up through the ground, or descend from the sky. Normal Jammys have standard stats; Angry Jammys move 50% faster but deal less cuddle damage; Strong Jammys have triple health; and Clever Jammys weave unpredictably when they get close to Spenny. When a Jammy catches Spenny, both play a short cuddle animation as contact damage is dealt. A Jammytron appears for every 20 Jammys spawned; this armored variant fires slow, high-damage shots at Spenny. Reaching Gear 5 summons Fork, a powerful red fork boss; defeat Fork to complete the game. Cuddle damage starts at 35 and increases by 5 per campaign level, with Angry Jammys dealing 60% of the normal amount. Sending a Jammy home earns **25 XP** at player level 1; each player level adds 1 XP to newly spawned Jammys' reward and a small 0.1 health. A small XP popup appears briefly when a Jammy is sent home. Spenny can level up at most five times during any one campaign level; excess XP is kept toward the next level and can trigger further levels after extracting into the next campaign level.



Spenny's max health rises by 10 on each player level-up, and every level-up fully restores his health. Player gear progresses through five tiers, with a different weapon at each tier: GEAR 1 is the starter blaster; GEAR 2 at player level 10 unlocks a rapid-fire heavy blaster; GEAR 3 at level 20 fires a faster three-bullet spread; GEAR 4 at level 30 is a fast-firing, wider, longer-range flamethrower that pierces multiple Jammys; and GEAR 5 at level 40 is a huge, piercing laser cannon with exceptional range and damage. Spenny's sprite gradually transforms into a spoon from GEAR 2 and becomes a full spoon at GEAR 5. Player progression caps at level 50. Spenny now sports a cap and shades, while rounded silhouettes and extra highlights give the character sprites more detail. The HUD shows game level, banked and carried cash, XP, player level, health, and active gear. Player level 2 takes 100 XP, and each later player level requires 50 more XP than the previous one, up to the level cap.

Jammys use varied entrances and pursue Spenny as he travels. Keep moving to avoid their attacks and separate a crowd before they surround you.

## Health and floor hazards

Spenny starts with 100 health, shown in the HUD health bar. A normal Jammy cuddle removes 35 health on campaign level 1, plus 5 more damage for each later campaign level. Stepping on a floor spike trap removes 25 health; a shorter cuddle cooldown makes close contact more dangerous. Running out of health ends the run. Scattered puddles slow Spenny's movement while he is in them, so steer around the slick patches and spike traps on the route.

## Controls

- **WASD** or **arrow keys**: move
- **Mouse**: aim
- **Left mouse button** or **Space**: fire bullets
- **Hold E** at the bank's outside control panel to disable its lasers, then beside each money bag to collect it; hold **E** at the helicopter to extract
- Use the on-screen button to start or play again.

{ den, whenSteam, ... }:
{
  den.aspects.valou.provides.hogwarts.includes = whenSteam (
    with den.aspects.applications.gaming.games;
    [
      alan-wake
      alan-wakes-american-nightmare
      bit-trip-runner
      borderlands-goty
      borderlands4
      broforce
      costume-quest2
      counter-strike2
      crisol-theater-of-idols
      darwins-paradox
      fallout76
      la-noire
      monster-hunter-world
      psychonauts
      slay-the-spire
      sulfur
      super-meat-boy
      the-count-lucanor
      the-plucky-squire
      wh40k-rogue-trader
    ]
  );
}

final: prev: {
  # stolen from here: https://github.com/NixOS/nixpkgs/pull/524488#issuecomment-4558298012
  gamescope = prev.gamescope.overrideAttrs (oa: {
    postPatch = (oa.postPatch or "") + ''
      substituteInPlace src/Utils/Process.cpp \
        --replace-fail 'RestoreFdLimit();' 'prctl(PR_CAP_AMBIENT, PR_CAP_AMBIENT_LOWER, 23, 0, 0); RestoreFdLimit();'
    '';
  });
}

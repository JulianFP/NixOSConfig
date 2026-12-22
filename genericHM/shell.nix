{
  config,
  osConfig,
  lib,
  pkgs,
  #set to true on storage constrained hosts to use gitMinimal and not include nixvim
  storageOptimised ? false,
  ...
}:

# config for some shell stuff shared by julian and root user of JuliansFramework
{
  imports = [ ] ++ lib.optionals (!storageOptimised) [ ./commonNeovim.nix ];

  #zsh
  programs.zsh = {
    enable = true;
    dotDir = "${config.xdg.configHome}/zsh";
    enableCompletion = true;
    shellAliases = {
      # set vi and vim as aliases for neovim
      vi = "nvim";
      vim = "nvim";
      sudo = "sudo "; # https://askubuntu.com/questions/22037/aliases-not-available-when-using-sudo
      root = "machinectl shell --uid 0";
    };
    oh-my-zsh = {
      enable = true;
      plugins = [ "git" ];
      custom =
        if config.home.username == "root" then "${config.programs.zsh.dotDir}/ohMyZshCustom" else "";
      theme = if config.home.username == "root" then "juanghurtado-rootPatch" else "juanghurtado";
    };
    #environmental variables for zsh session
    sessionVariables = {
      EDITOR = "nvim"; # set neovim as default editor
    };
    initContent = ''
      h=()
      if [[ -r ~/.ssh/config ]]; then
        h=($h ''${''${''${(@M)''${(f)"$(cat ~/.ssh/config)"}:#Host *}#Host }:#*[*?]*})
      fi
      if [[ -r ~/.ssh/known_hosts ]]; then
        h=($h ''${''${''${(f)"$(cat ~/.ssh/known_hosts{,2} || true)"}%%\ *}%%,*}) 2>/dev/null
      fi
      if [[ $#h -gt 0 ]]; then
        zstyle ':completion:*:ssh:*' hosts $h
        zstyle ':completion:*:slogin:*' hosts $h
        zstyle ':completion:*:scp:*' hosts $h
      fi
    '';
  };

  #ssh
  programs.ssh = {
    enable = true;
    enableDefaultConfig = false;
    settings = {
      "Ionos1" = {
        HostName = "82.165.49.241";
        User = "root";
      };
      "Ionos2" = {
        HostName = "85.215.33.173";
        User = "root";
      };
      "project-w_urz" = {
        HostName = "project-w.urz.uni-heidelberg.de";
        User = "debian";
      };
      "project-w-runner_urz" = {
        HostName = "129.206.119.205";
        User = "localadmin";
      };
      "project-w-runner_urz_2" = {
        HostName = "129.206.119.206";
        User = "localadmin";
      };
      "ssc-whisper" = {
        HostName = "ssc-whisper.iwr.uni-heidelberg.de";
        User = "jpartanen";
      };
      "ssc-hgscomp01" = {
        HostName = "hgscomp01.iwr.uni-heidelberg.de";
        User = "partanen";
        Port = 6205;
      };
    }
    // lib.optionalAttrs (lib.hasAttrByPath [ "myModules" "nebula" "serverNetwork" ] osConfig) (
      builtins.mapAttrs (_: v: {
        # my nebula devices
        HostName = v;
        User = "root";
      }) osConfig.myModules.nebula."serverNetwork".ipMap
    );
  };

  # git
  programs.git = {
    enable = true;
    package = if storageOptimised then pkgs.gitMinimal else pkgs.git;
    #a lot of this is stolen from this great blog post: https://blog.gitbutler.com/how-git-core-devs-configure-git/
    settings = {
      user = {
        name = "JulianFP";
        email = "julian@partanengroup.de";
      };
      column.ui = "auto"; # makes commands like git branch, git status, git tag print their output in multiple columns
      branch.sort = "-committerdate"; # sort branches in git branch output by commit date instead of alphabetically
      tag.sort = "version:refname"; # sort tags by version number instead of alphabetically
      init.defaultBranch = "main"; # change default branch for git init
      diff = {
        algorithm = "histogram"; # improved version of the default diff algorithm that shows better/easier to understand output in some cases
        colorMoved = "plain"; # instead of just showing as deletion and insertion highlight moved code in different colors
        mnemonicPrefix = true; # instead of generic a/ b/ prefixes use prefixes to indicate what actually is being compared, e.g. index vs. working tree
        renames = true; # detect if file has been renamed
      };
      push = {
        autoSetupRemote = true; # automatically create remote branch if it doesn't exist yet
        followTags = true; # also push all local tags
      };
      fetch = {
        #prune branches, tags, etc. if deleted remotely
        prune = true;
        pruneTags = true;
        all = true;
      };
      pull.rebase = true; # automatically rebase on pull
      help.autocorrect = "prompt"; # If a command was mistyped git tries to guess the correct command and asks if that should be run instead
      commit.verbose = true; # show git diff in git commit window to help with writing commit messages
    };
  };

  home.file."${config.programs.zsh.dotDir}/ohMyZshCustom/themes/juanghurtado-rootPatch.zsh-theme" = {
    enable = if config.home.username == "root" then true else false;
    source = ./juanghurtado-rootPatch.zsh-theme;
  };
}

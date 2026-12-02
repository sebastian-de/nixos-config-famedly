{
  default = "allow";
  tools = {
    terminal = {
      always_deny = [
        # no privilege escalation
        {
          pattern = "^sudo\\b";
        }
        # all ssh* tools
        {
          pattern = "^ssh";
        }
        {
          pattern = "^(scp|sftp)\\b";
        }
      ];
    };
  };
}

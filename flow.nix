{ inputs, system }:

{ flow }:

flow.new {
  about = {
    name = "detsys/hello-minnows";
    description = "Run a hello-minnows service";
    flakeref = "non-applicable";
    tags = [
      "demonstration"
      "local access"
    ];
    docs = ./README-flow.md;

    examples = [
      # {
      #   title = "Enable a `bash` debug shell";
      #   tags = [ ];
      #   text = ./example1.md;
      # }
    ];
  };

  capabilities = { };

  resources = {
    users.user = {
      description = "User under which to run the service";
      example = "hello-minnows";
    };

    groups.group = {
      description = "Group under which to run the service";
      example = "hello-minnows";
    };
  };

  interface = { };

  implementation =
    {
      this,
      flowContext,
      pkgs,
      resources,
      ...
    }:
    {
      systemd.services.hello-minnows = {
        Install.WantedBy = [
          "multi-user.target"
        ];
        Service.Environment = {
          SSL_CERT_FILE = "${pkgs.cacert}/etc/ssl/certs/ca-bundle.crt";
        };
        Service.User = resources.users.user.name;
        Service.Group = resources.groups.group.name;
        Service.Type = "exec";
        Service.KillSignal = "SIGKILL";
        Service.ExecStart = "${inputs.self.packages.${system}.default}/bin/hello-minnows";
      };
    };
}

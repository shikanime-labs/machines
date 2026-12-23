_:

{
  mkCominScrapeConfig = { hostName, cluster }: {
    job_name = "comin";
    static_configs = [ { targets = [ "127.0.0.1:4243" ]; } ];
    relabel_configs = [
      {
        target_label = "instance";
        replacement = hostName;
      }
      {
        target_label = "cluster";
        replacement = cluster;
      }
    ];
  };

  mkNodeScrapeConfig = { hostName, cluster }: {
    job_name = "node";
    static_configs = [ { targets = [ "127.0.0.1:9100" ]; } ];
    relabel_configs = [
      {
        target_label = "instance";
        replacement = hostName;
      }
      {
        target_label = "cluster";
        replacement = cluster;
      }
      {
        target_label = "job";
        replacement = "node-exporter";
      }
    ];
  };
}

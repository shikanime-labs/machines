_:

{
  mkCominScrapeConfig = { cluster, hostName }: {
    job_name = "comin";
    relabel_configs = [
      {
        replacement = hostName;
        target_label = "instance";
      }
      {
        replacement = cluster;
        target_label = "cluster";
      }
    ];
    static_configs = [ { targets = [ "127.0.0.1:4243" ]; } ];
  };
  mkNodeScrapeConfig = { cluster, hostName }: {
    job_name = "node";
    relabel_configs = [
      {
        replacement = hostName;
        target_label = "instance";
      }
      {
        replacement = cluster;
        target_label = "cluster";
      }
      {
        replacement = "node-exporter";
        target_label = "job";
      }
    ];
    static_configs = [ { targets = [ "127.0.0.1:9100" ]; } ];
  };
}

resource "airbyte_connection" "ga4_bigquery" {
  name           = "GA4 → BigQuery"
  source_id      = airbyte_source.ga4.source_id
  destination_id = airbyte_destination.bigquery.destination_id
  prefix         = "raw_ga4_"

  schedule = local.schedule_config

  configurations = {
    streams = [
      {
        name      = "devices",
        sync_mode = "incremental_deduped_history",
      },
      {
        name      = "locations",
        sync_mode = "incremental_deduped_history",
      },
      {
        name      = "pages",
        sync_mode = "incremental_deduped_history"
      },
      {
        name      = "traffic_sources",
        sync_mode = "incremental_deduped_history"
      },
      {
        name      = "events_report",
        sync_mode = "incremental_deduped_history"
      }
    ]
  }
}

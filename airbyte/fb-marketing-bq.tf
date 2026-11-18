resource "airbyte_connection" "fb_marketing_bq" {
  name           = "FB Marketing → BigQuery"
  source_id      = airbyte_source.fb_marketing.source_id
  destination_id = airbyte_destination.bigquery.destination_id
  prefix         = "raw_fb_marketing_"

  schedule = local.schedule_config

  configurations = {
    streams = [
      {
        name      = "ads"
        sync_mode = "incremental_deduped_history"
      },
      {
        name      = "ads_insights"
        sync_mode = "incremental_deduped_history"
      },
      {
        name      = "campaigns"
        sync_mode = "incremental_deduped_history"
      }
    ]
  }
}

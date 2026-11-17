resource "airbyte_connection" "fb_pages_bq" {
  name           = "GSO Main FB Page → BigQuery"
  source_id      = airbyte_source.fb_pages.source_id
  destination_id = airbyte_destination.bigquery.destination_id
  prefix         = "raw_fb_page_gso_"

  schedule = local.schedule_config

  configurations = {
    # not all support incremental refreshes
    streams = [
      {
        name      = "page"
        sync_mode = "full_refresh_overwrite_deduped"
      },
      {
        name      = "page_insights"
        sync_mode = "incremental_deduped_history"
      },
      {
        name      = "post"
        sync_mode = "incremental_deduped_history"
      },
      {
        name      = "post_insights"
        sync_mode = "full_refresh_overwrite_deduped"
      }
    ]
  }
}

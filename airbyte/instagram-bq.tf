resource "airbyte_connection" "instagram_bq" {
  name           = "Instagram → BigQuery"
  source_id      = airbyte_source.instagram.source_id
  destination_id = airbyte_destination.bigquery.destination_id
  prefix         = "raw_instagram_"

  schedule = local.schedule_config

  configurations = {
    streams = [
      {
        name      = "media"
        sync_mode = "full_refresh_overwrite_deduped"

      },
      {
        name      = "media_insights"
        sync_mode = "full_refresh_overwrite_deduped"

      },
      {
        name      = "stories"
        sync_mode = "full_refresh_overwrite_deduped"

      },
      {
        name      = "story_insights"
        sync_mode = "full_refresh_overwrite_deduped"
        # not provided by default
        primary_key = [
          [
            "id"
          ]
        ]
      },
      {
        # only stream that supports incremental
        name      = "user_insights"
        sync_mode = "incremental_deduped_history"
      },
      {
        name      = "user_lifetime_insights"
        sync_mode = "full_refresh_overwrite_deduped"
      }
    ]
  }
}

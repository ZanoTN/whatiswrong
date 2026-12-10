# SQLite support (docker_compose_configs/docker-compose.sqlite.*): the schema and migrations
# use PostgreSQL's jsonb, which SQLite stores as a plain json column.
ActiveSupport.on_load(:active_record_sqlite3adapter) do
  ActiveRecord::ConnectionAdapters::SQLite3::TableDefinition.class_eval do
    def jsonb(*names, **options)
      json(*names, **options)
    end
  end
end

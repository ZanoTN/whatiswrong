Ransack.configure do |config|
  # Date filters send a plain date: "until" must include the whole day
  config.add_predicate "lteq_end_of_day",
    arel_predicate: "lteq",
    formatter: proc { |value| value.end_of_day },
    type: :date
end

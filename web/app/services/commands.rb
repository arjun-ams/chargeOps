module Commands
  STREAM = "ocpp:commands"
  # The reason a command cannot be sent, in words for the person who clicked.
  NotPossible = Class.new(StandardError)
end

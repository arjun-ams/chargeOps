# A command's progress, as colour, icon and word.
class CommandStateComponent < ViewComponent::Base
  STATES = {
    "sending" => [ "Sending", "text-warn", "◔" ], "accepted" => [ "Accepted", "text-ok", "✓" ],
    "rejected" => [ "Rejected", "text-bad", "⊘" ], "timed_out" => [ "Timed out", "text-off", "○" ]
  }.freeze

  def initialize(command)
    @command = command
  end

  def call
    word, colour, icon = STATES.fetch(@command.status)
    # Say what the charger said when it differs, such as "NotSupported".
    word = "#{word} (#{@command.charger_answer})" if @command.status == "rejected" && @command.charger_answer != "Rejected"
    tag.span(class: "font-semibold #{colour}") { tag.span(icon, "aria-hidden": true) + " " + word }
  end
end

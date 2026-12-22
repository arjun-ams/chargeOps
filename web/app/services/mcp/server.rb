module Mcp
  # Offers the tool classes to an outside AI app as one user.
  class Server
    TOOLS = [ ListChargersTool, ChargerStatusTool, FaultHistoryTool, SessionDetailsTool,
      SiteSummaryTool, ActionStatusTool, ResetChargerTool ].freeze

    # A call may name any tool, so that a refusal is explained and logged by the tool itself.
    # The list only shows what the user's role may use.
    def self.for(user, listing:)
      tools = listing ? TOOLS.select { |tool| tool.roles.include?(user.role) } : TOOLS

      MCP::Server.new(name: "chargeops", version: "1.0.0",
        instructions: "Live data about one company's EV chargers. Times are Indian time, money is in rupees.",
        tools: tools.map { |tool| adapt(tool, user) },
        # Our tools check their own inputs, and record what was refused.
        configuration: MCP::Configuration.new(validate_tool_call_arguments: false))
    end

    def self.adapt(tool, user)
      MCP::Tool.define(name: tool.tool_name, description: tool.description, input_schema: schema(tool)) do |server_context: nil, **inputs|
        result = tool.call(user: user, inputs: inputs)
        MCP::Tool::Response.new([ { type: "text", text: result.to_json } ], error: result.key?(:error))
      end
    end

    def self.schema(tool)
      properties = tool.inputs.to_h do |input|
        [ input.name, { type: "string", description: input.help, enum: input.values }.compact ]
      end
      required = tool.inputs.select(&:required).map(&:name)

      { type: "object", properties: properties, required: (required if required.any?) }.compact
    end
    private_class_method :adapt, :schema
  end
end

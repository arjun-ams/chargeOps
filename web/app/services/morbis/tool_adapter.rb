module Morbis
  # Turns our tool classes into RubyLLM tools for one user.
  class ToolAdapter
    # before is told what is about to run; after gets the result, for the cards.
    def self.for(user, before:, after:)
      Mcp::Server::TOOLS.select { |tool| tool.roles.include?(user.role) }.map do |tool|
        adapt(tool, user, before, after).new
      end
    end

    def self.adapt(tool, user, before, after)
      Class.new(RubyLLM::Tool) do
        description tool.description
        parameters(Mcp::Server.schema(tool).deep_stringify_keys)
        define_method(:name) { tool.tool_name }
        define_method(:execute) do |**inputs|
          before.call(tool.tool_name, inputs.stringify_keys)
          result = tool.call(user: user, inputs: inputs)
          after.call(tool.tool_name, result)
          result.to_json
        end
      end
    end
    private_class_method :adapt
  end
end

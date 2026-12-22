module Morbis
  # The screen shows plain text, so formatting marks an AI adds anyway are taken out.
  class Plain
    def self.call(text)
      lines = text.to_s.lines(chomp: true).filter_map do |line|
        next if line.match?(/\A\s*\|?[\s:|-]*-{3,}[\s:|-]*\z/) # a table's divider

        line = line.strip.delete_prefix("|").delete_suffix("|").split("|").map(&:strip).join(" · ") if line.match?(/\A\s*\|.*\|\s*\z/)
        line.sub(/\A\s*\#{1,6}\s+/, "").sub(/\A(\s*)[*-]\s+/, '\1• ').gsub(/\*\*|__|`/, "").gsub(/(?<![\w*])\*([^*\n]+)\*(?![\w*])/, '\1')
      end
      lines.join("\n").gsub(/\n{3,}/, "\n\n").strip
    end
  end
end

require 'rbconfig'

module RubyDiver
  module Util
    class Disk
      def self.available_bytes(path)
        # Ensure the directory exists or get the parent
        check_path = File.exist?(path) ? path : File.dirname(path)
        
        case RbConfig::CONFIG['host_os']
        when /darwin|linux/
          begin
            # Use 'df -k' to get available space in KB, then convert to bytes
            # Output format: Filesystem 1024-blocks Used Available Capacity ...
            output = `df -k "#{check_path}" 2>/dev/null`.split("\n").last
            return Float::INFINITY unless output
            
            available_kb = output.split(/\s+/)[3].to_i
            available_kb * 1024
          rescue
            Float::INFINITY # Fallback if command fails
          end
        when /mswin|mingw/
          begin
            # Windows equivalent using wmic or powershell
            output = `powershell -Command "(Get-PSDrive -Name $((Get-Item '#{check_path}').PSDrive.Name)).Free" 2>$null`
            output.strip.to_i
          rescue
            Float::INFINITY
          end
        else
          Float::INFINITY
        end
      end

      def self.open_in_explorer(path)
        return unless File.exist?(path)
        
        cmd = case RbConfig::CONFIG['host_os']
              when /darwin/ then "open '#{path}'"
              when /mswin|mingw/ then "explorer '#{path.gsub('/', '\\')}'"
              else "xdg-open '#{path}'"
              end
        system(cmd)
      end
    end
  end
end

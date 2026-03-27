require 'spec_helper'
require 'ruby_diver/util/audit_logger'
require 'fileutils'
require 'tmpdir'

RSpec.describe RubyDiver::Util::AuditLogger do
  let(:tmp_dir) { Dir.mktmpdir('audit_logger_test') }
  let(:logger) { described_class.new(tmp_dir) }

  after do
    FileUtils.remove_entry(tmp_dir)
  end

  describe '#initialize' do
    it 'creates a log file with a header' do
      expect(File.exist?(logger.log_path)).to be true
      content = File.read(logger.log_path)
      expect(content).to include('RubyDiver Extraction Audit Log')
      expect(content).to include('Started: ')
    end
  end

  describe '#write' do
    it 'writes a simple message' do
      logger.write("COPIED: source -> target")
      content = File.read(logger.log_path)
      expect(content).to match(/\[\d{2}:\d{2}:\d{2}\] COPIED: source -> target/)
    end

    it 'appends file stats if source_path is provided and exists' do
      source_file = File.join(tmp_dir, 'source.txt')
      File.write(source_file, 'hello')
      
      logger.write("MOVED: source -> target", source_file)
      content = File.read(logger.log_path)
      
      expect(content).to match(/MOVED: source -> target \| Size: 5 B \| Mod: \d{4}-\d{2}-\d{2}/)
    end
  end
end

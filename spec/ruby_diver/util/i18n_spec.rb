require 'spec_helper'
require 'ruby_diver/util/i18n'

RSpec.describe RubyDiver::Util::I18n do
  describe '.t' do
    it 'returns the English translation for an existing key' do
      expect(described_class.t('English', :start)).to eq("🚀 START EXTRACTION")
    end

    it 'returns the Chinese translation for an existing key' do
      expect(described_class.t('简体中文', :start)).to eq("🚀 开始提取")
    end

    it 'returns the key as a string if the language does not exist' do
      expect(described_class.t('French', :start)).to eq("start")
    end

    it 'returns the key as a string if the key does not exist' do
      expect(described_class.t('English', :non_existent_key)).to eq("non_existent_key")
    end
  end
end

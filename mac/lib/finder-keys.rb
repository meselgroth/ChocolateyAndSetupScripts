#!/usr/bin/ruby
require 'json'
require 'fileutils'
require 'tempfile'

module FinderKeys
  DESCRIPTION = 'mac-setup: Return opens Finder items outside text fields'.freeze

  def self.merge(config, asset)
    raise 'Expected a Karabiner configuration object' unless config.is_a?(Hash)
    rule = asset.fetch('rules').find { |entry| entry['description'] == DESCRIPTION }
    raise 'Missing managed Finder rule' unless rule && rule['manipulators'].is_a?(Array)
    profiles = config.fetch('profiles')
    raise 'Expected nonempty Karabiner profiles' unless profiles.is_a?(Array) && !profiles.empty? && profiles.all? { |profile| profile.is_a?(Hash) }
    selected = profiles.select { |profile| profile['selected'] == true }
    raise 'Expected exactly one selected Karabiner profile; select one in Karabiner first' unless selected.size == 1
    profile = selected.first
    profile['complex_modifications'] = {} unless profile.key?('complex_modifications')
    complex = profile['complex_modifications']
    raise 'Expected complex_modifications object' unless complex.is_a?(Hash)
    complex['rules'] = [] unless complex.key?('rules')
    rules = complex['rules']
    raise 'Expected complex modification rules' unless rules.is_a?(Array) && rules.all? { |entry| entry.is_a?(Hash) }
    # Put the managed rule first so an existing general Return rule cannot mask it.
    # All other profiles, mappings, device options and global settings are retained.
    complex['rules'] = [rule] + rules.reject { |entry| entry['description'] == DESCRIPTION }
    config
  end
end

if $PROGRAM_NAME == __FILE__
  path, source = ARGV
  abort 'Expected configuration and rule asset paths' unless source
  path = File.realpath(path) if File.symlink?(path)
  original = File.exist?(path) ? File.read(path) : nil
  config = original ? JSON.parse(original) : {
    'profiles' => [{ 'name' => 'Default profile', 'selected' => true, 'fn_function_keys' => [] }]
  }
  result = FinderKeys.merge(config, JSON.parse(File.read(source)))
  # Leave an already-correct config byte-for-byte intact on repeat runs.
  unless original && JSON.parse(original) == result
    FileUtils.mkdir_p(File.dirname(path))
    Tempfile.create(['karabiner', '.json'], File.dirname(path)) do |file|
      file.write(JSON.pretty_generate(result) + "\n")
      file.close
      File.chmod(File.exist?(path) ? File.stat(path).mode & 0777 : 0600, file.path)
      File.rename(file.path, path)
    end
  end
end

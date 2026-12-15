#!/usr/bin/ruby
require 'rexml/document'
require 'open3'

module ITerm2Settings
  DOMAIN = 'com.googlecode.iterm2'.freeze

  def self.entries(dict)
    raise 'iTerm2 settings must contain a dictionary' unless dict && dict.name == 'dict'
    elements = dict.elements.to_a
    raise 'Invalid iTerm2 settings dictionary' unless elements.length.even?
    pairs = elements.each_slice(2).to_a
    raise 'Invalid iTerm2 setting key' unless pairs.all? { |key, _| key.name == 'key' && key.text }
    result = pairs.map { |key, value| [key.text, value] }.to_h
    raise 'Duplicate iTerm2 setting key' unless result.size == pairs.size
    result
  end

  def self.profiles(array)
    raise 'iTerm2 profiles must be an array' unless array.name == 'array'
    result = {}
    array.elements.each do |profile|
      guid = entries(profile)['Guid']
      raise 'iTerm2 profile needs a unique Guid' unless guid && guid.name == 'string' && !guid.text.to_s.empty? && !result.key?(guid.text)
      result[guid.text] = profile
    end
    result
  end

  # Saved keys win; unrelated keys and profiles are retained, including per-profile keys.
  def self.merge_dict(current, saved)
    merged = entries(current).merge(entries(saved))
    result = REXML::Element.new('dict')
    merged.each do |key, value|
      result.add_element('key').text = key
      result.add_element(value.deep_clone)
    end
    result
  end

  def self.values(saved_xml, current_xml, home = Dir.home)
    saved = entries(REXML::Document.new(saved_xml).elements['plist/dict'])
    current = entries(REXML::Document.new(current_xml).elements['plist/dict'])
    if saved.key?('New Bookmarks')
      wanted = profiles(saved.fetch('New Bookmarks'))
      existing = current.key?('New Bookmarks') ? profiles(current.fetch('New Bookmarks')) : {}
      wanted.each_value do |profile|
        directory = entries(profile)['Working Directory']
        directory.text = home if directory && directory.name == 'string' && directory.text == '~'
      end
      wanted.each do |guid, profile|
        existing[guid] = existing.key?(guid) ? merge_dict(existing[guid], profile) : profile
      end
      combined = REXML::Element.new('array')
      existing.each_value { |profile| combined.add_element(profile.deep_clone) }
      saved['New Bookmarks'] = combined
    end
    saved
  end

  def self.restore(saved_xml, current_xml)
    values(saved_xml, current_xml).each do |key, value|
      success = yield('defaults', 'write', DOMAIN, key, value.to_s)
      raise "Could not restore iTerm2 setting: #{key}" unless success
    end
  end
end

if $PROGRAM_NAME == __FILE__
  current, error, status = Open3.capture3('defaults', 'export', ITerm2Settings::DOMAIN, '-')
  unless status.success?
    # A fresh installation has no preference domain yet. Other export errors stop setup.
    domains, list_error, list_status = Open3.capture3('defaults', 'domains')
    raise "Could not read iTerm2 preferences: #{error} #{list_error}" unless list_status.success?
    raise "Could not export iTerm2 preferences: #{error}" if domains.split(/,\s*/).map(&:strip).include?(ITerm2Settings::DOMAIN)
    current = '<plist><dict/></plist>'
  end
  ITerm2Settings.restore(File.read(ARGV.fetch(0)), current) { |*command| system(*command) }
end

#!/usr/bin/ruby
require 'rexml/document'

# Write only saved keys, retaining preferences that are absent from the snapshot.
module RectangleSettings
  def self.restore(path)
    dict = REXML::Document.new(File.read(path)).elements['plist/dict']
    raise 'Rectangle settings must contain a dictionary' unless dict
    entries = dict.elements.to_a
    raise 'Invalid Rectangle settings dictionary' unless entries.length.even?
    pairs = entries.each_slice(2).to_a
    raise 'Invalid Rectangle setting key' unless pairs.all? { |key, _| key.name == 'key' && key.text }
    pairs.each do |key, value|
      success = yield('defaults', 'write', 'com.knollsoft.Rectangle', key.text, value.to_s)
      raise "Could not restore Rectangle setting: #{key.text}" unless success
    end
  end
end

if $PROGRAM_NAME == __FILE__
  RectangleSettings.restore(ARGV.fetch(0)) { |*command| system(*command) }
end

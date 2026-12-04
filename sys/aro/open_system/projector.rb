# frozen_string_literal: true

=begin

  projector.rb

  aro dom projector.

  by i2097i

=end

# this is a set of classes that run in-memory with data from:
#   the ma_ain open_system menu item's action_data (open_system_space)
#   the glyph's (is kind_of menu item) action_data (glyph_action_data)
#
#
module Aro
  module Dom
    class Projector

      DIRECTIONS = {
        north: 0,
        south: 1,
        east: 2,
        west: 3
      }

      DEFAULT_GLYPH = {
        "direction": 0,
        "position": {"x": 0, "y": 0, "z": 0},
        "rotation": {"x": 0, "y": 0, "z": 0},
        "oss_om_type": :json_store
      }

      DEFAULT_SPACE = {
        "perspecticus": [],
        "objecticus": [],
        "camera_position": {"x": 1, "y": 1, "z": 1},
        "camera_rotation": {"x": 1, "y": 1, "z": 1},
      }

      attr_accessor :is_projecting
      attr_accessor :glyph_uuid
      attr_accessor :open_system_space
      attr_accessor :glyph_action_data

      # a projector generates and manages open_system space
      # a projector projects a glyph onto a display
      # a projector receives user input on behalf of the glyph
      # a projector modifies the attributes of a glyph in accordance with user input

      def self.valid_open_system_space_data?(data = {})
        default_space_keys = Aro::Dom::Projector::DEFAULT_SPACE.keys.map{|k| k.to_s}
        !data.nil? &&
        !data.empty? &&
        data.kind_of?(Hash) &&
        (default_space_keys & data.keys).count == default_space_keys.count
      end

      def self.valid_open_system_glyph_data?(data = {})
        default_glyph_keys = Aro::Dom::Projector::DEFAULT_GLYPH.keys.map{|k| k.to_s}
        !data.nil? &&
        !data.empty? &&
        data.kind_of?(Hash) &&
        (default_glyph_keys & data.keys).count == default_glyph_keys.count
      end

      def initialize(projected_from_glyph)
        self.glyph_action_data = {} # initialize
        self.open_system_space = {} # initialize
        self.is_projecting = false
        self.glyph_uuid = projected_from_glyph.uuid
        reload!
      end

      def reload!
        unless self.class.valid_open_system_glyph_data?(
          glyph.open_system_action_data
        )
          glyph.aro_file.write!(
            {
              "action_data": Aro::Dom::Projector::DEFAULT_GLYPH.dup.deep_stringify_keys
            }
          )

          glyph.store.clear_cache!
        end

        self.glyph_action_data = glyph.open_system_action_data.merge({uuid: glyph.uuid})

        open_system_data = Aro::Dom::Oss_OpenSystem.instance.runtime_data["open_system_action_data"]

        # load projector with open_system_space
        if open_system_data.nil? ||
          !open_system_data.kind_of?(Hash) ||
          !self.class.valid_open_system_space_data?(open_system_data)

          # set up default open_system_space
          self.open_system_space = Aro::Dom::Projector::DEFAULT_SPACE.dup.deep_stringify_keys
        else
          self.open_system_space = open_system_data
        end
        self.open_system_space["perspecticus"] = []
        self.open_system_space["objecticus"] = []
        glyph.cubicus.menu_items.each{|menu_item|
          # get open_system_action_data
          item_data = menu_item.open_system_action_data
          unless self.class.valid_open_system_glyph_data?(item_data)
            # add new item to open space

            menu_item.aro_file.write!({
              "action_data": Aro::Dom::Projector::DEFAULT_GLYPH.dup.deep_stringify_keys
            })
          end

          # only store the menu_item uuid references in open_system_space cubicus data
          self.open_system_space[
            menu_item.kind_of?(Aro::Dom::Objecticus) ? "objecticus" : "perspecticus"
          ] << menu_item.open_system_action_data.merge(
            {uuid: menu_item.uuid, localized_name: menu_item.localized_name}
          );
        }

        # this writes the cubicus open_system space action_data
        Aro::Dom::Oss_OpenSystem.instance.update_runtime_open_system(self.open_system_space)

      end

      def validate_projector_input!(data)
        ["position", "rotation"].each{|k|
          # rotation data is optional
          next if k.to_sym == :rotation && !data.keys.include?(k)

          raise "#{data[k].class} #{data[k]} invalid #{k} data! #{data[k]}" unless data[k].kind_of?(Hash) &&
            ["x", "y", "z"].all?{|vk|
              data[k].keys.include?(vk) &&
              !data[k][vk].nil? &&
              data[k][vk].kind_of?(Numeric)
            }
        }
      end

      def project!
        if FDot::DISPLAY_MODES[:terminal] == FDot::Based::Interface.instance.display_mode
          Aro::P.say(self.class.name)
          Aro::P.say("open_system_space cannot be run in FDot::DISPLAY_MODES[:terminal] display mode!")
          Aro::P.say("this must be done in the FDot::DISPLAY_MODES[:websockets] display mode.")
          return
        end
        Aro::V.say(__method__)
        self.is_projecting = true
        FDot::Based::Cubicus.project_open_system(
          {
            open_system_space: self.open_system_space,
            projected_from_data: self.glyph_action_data
          },
          Proc.new{|projector_input|
            validate_projector_input!(projector_input)

            if projector_input["uuid"].nil?
              # not used right now
              # todo: evolve create_glyph menu item into open_system admin menu
              # update open_system_space
              Aro::Dom::Oss_OpenSystem.instance.current_projector.open_system_space["camera_position"] = projector_input["position"]
              Aro::Dom::Oss_OpenSystem.instance.current_projector.open_system_space["camera_rotation"] = projector_input["rotation"]
              Aro::Dom::Oss_OpenSystem.instance.update_runtime_open_system(
                Aro::Dom::Oss_OpenSystem.instance.current_projector.open_system_space
              )
            else
              # update projected_from
              raise "invalid projector_input!" unless projector_input["uuid"] == Aro::Dom::Oss_OpenSystem.instance.current_projector.glyph_uuid
              d = Aro::Dom::Oss_OpenSystem.instance.current_projector.glyph.open_system_action_data
              d["position"] = projector_input["position"]
              d["rotation"] = projector_input["rotation"] if projector_input.keys.include?("rotation")
              Aro::Dom::Oss_OpenSystem.instance.current_projector.glyph.aro_file.write!({"action_data": d})
            end
            Aro::Dom::Oss_OpenSystem.instance.current_projector.reload!
            Aro::Dom::Oss_OpenSystem.instance.current_projector.project!
          }
        )

        self.is_projecting = false
      end

      def glyph
        @glyph ||= Aro::Dom::Glyph.find_by(uuid: self.glyph_uuid)
      end

      def direction_name
        Aro::Dom::Projector::DIRECTIONS.select{|k, v| v == self.glyph_action_data["direction"]}.first[0]
      end

      # FDot::Based::Cubicus delegate
      def current_display
        (TTY::Font.new(:standard).write(
          glyph.localized_name,
          letter_spacing: 1
        ).split("\n") + [
          "the glyph is facing #{direction_name}.",
          "the glyph's position is #{self.glyph_action_data["position"]}.",
        ]).join("\n")
      end

      # FDot::Based::Cubicus delegate
      def current_controls
        [] # empty controls asserts keyboard movement in cubicus
      end

      # FDot::Based::Cubicus delegate
      def respond_to_control(keyboard_event)
        Aro::P.say("received #{keyboard_event} in #{__method__}")
      end

    end

  end
end
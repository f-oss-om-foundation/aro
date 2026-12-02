# frozen_string_literal: true

=begin

  designer.rb

  aro dom designer.

  by i2097i

=end

module Aro
  module Dom
    class Designer
      ITEM_TITLE_JUSTIFY = 28

      def self.design_oss_om
        oss_home_path = File.expand_path(Dir.pwd)
        Aro::P.say("set up oss_om home directory in '#{oss_home_path}'?")
        abs_home = Aro::Dom::Designer.get_new_value_from_user(
          "leave empty to use '#{oss_home_path}' as home.",
          "enter new path: "
        )
        raise "missing required value for oss_om home!" if abs_home.nil? && oss_home_path.nil?
        oss_home_path = abs_home.nil? ? oss_home_path : File.expand_path(abs_home)
        oss_om_base_dir = ::File.join(oss_home_path, Aro::Mancy::ARO_DIRECTORY.to_s)
        Aro::P.say("FileUtils.mkdir_p(#{oss_om_base_dir})")
        FileUtils.mkdir_p(oss_om_base_dir)

        Aro::P.say("Aro::Cor.set_ivar(:OSS_OM_HOME, #{oss_home_path})")
        Aro::Cor.set_ivar(:OSS_OM_HOME, oss_home_path)

        if ::File.expand_path(Dir.pwd) != Aro::Cor.ivar(:OSS_OM_HOME)
          Aro::P.say("run the following commands to continue:")
          Aro::P.say("$ cd #{Aro::Cor.ivar(:OSS_OM_HOME)} && oss_om")
          Aro::P.say("exiting...")
          Aro::Dom::Ma_ain.exec_quit!
        else
          Aro::Dom::Ma_ain.instance.reign!
        end
        design
      end

      def self.design
        if Aro::Cor.ivar(:OSS_OM_HOME).nil?
          design_oss_om
          return
        end

        Aro::P.say("Aro::Dom::Ma_ain.open!")
        Aro::P.say("loading aro gem v#{Aro::VERSION}...")
        Aro::Dom::Ma_ain.open!
        loop do
          selected_menu_item_uuid = Aro::P.default_select(
            "#{Aro::Dom::Ma_ain.instance.current_menu.localized_name}",
            Aro::Dom::Ma_ain.get_current_options
          )

          case selected_menu_item_uuid.to_sym
          when :back
            # todo: call_stack_bread_crumbs
            Aro::Dom::Ma_ain.open!
          when :open_menu
            design_menu(
              Aro::Dom::Ma_ain.instance.current_menu
            )
          else
            if Aro::Dom::Ma_ain.running?
              selected_menu_item = Aro::Dom::Ma_ain.instance.current_menu.menu_items.find_by(
                uuid: selected_menu_item_uuid
              )
              selected_menu_item.run!
            else
              design_menu_item(
                selected_menu_item_uuid,
                Aro::Dom::Ma_ain.instance.current_menu
              )
            end
          end
        end
      end

      def self.create_menu
        new_name = get_new_value_from_user(
          "#{Aro::Dom::Menu.name} #{I18n.t("open_menu.designer.#{__method__}")}"
        )

        unless new_name.nil? ||
            new_name.empty? ||
            new_name.kind_of?(FalseClass)

          # create menu active record with i18n_display_key
          new_menu = Aro::Dom::DataBase.open_menu(Aro::Dom::Locale.i18n_keyify_text(new_name))

          # open new menu in designer
          design_menu(new_menu)
        else
          Aro::P.say("#{new_name.inspect} is invalid")
        end
      end

      def self.create_menu_item(menu)
        return create_menu if menu.nil?

        new_name = get_new_value_from_user(
          "#{__method__} #{Aro::Dom::MenuItem.name} for menu: '#{I18n.t(menu.full_i18n_path)}'"
        )

        unless new_name.nil? ||
          new_name.empty? ||
          new_name.kind_of?(FalseClass)

          new_item = menu.generate_new_item(new_name)
          raise "error generating new item!" if new_item.nil?

          design_menu_item(new_item.uuid, menu)
        else
          Aro::P.say("#{new_name.inspect} is invalid")
          design_menu(menu)
        end
      end

      def self.design_menu(menu = nil)
        return create_menu if menu.nil?

        item_mapper = Proc.new{|mi|
          {
            name: "(edit_item)".ljust(ITEM_TITLE_JUSTIFY) +
              "#{mi.localized_name}".ljust(ITEM_TITLE_JUSTIFY) +
              "#{mi.class.name}(#{mi.id})".ljust(ITEM_TITLE_JUSTIFY),
            value: mi.uuid
          }
        }

        # action,value,class
        options = [
          {
            name: :back,
            value: :back
          },
          {
            name: "(#{Aro::Dom::Ma_ain::UNICODE_KEYS[:yinyang]}) toggle_run_mode".ljust(ITEM_TITLE_JUSTIFY) +
              ":#{Aro::Dom::Ma_ain::RUN_MODES[Aro::Dom::Ma_ain.instance.run_mode || Aro::Mancy::O]}".ljust(ITEM_TITLE_JUSTIFY) +
              "available_modes: #{Aro::Dom::Ma_ain::RUN_MODES.to_s}".ljust(ITEM_TITLE_JUSTIFY),
            value: :toggle_run_mode
          },
          {
            name: "(#{Aro::Dom::Ma_ain::UNICODE_KEYS[:yinyang]}) open_shell".ljust(ITEM_TITLE_JUSTIFY) +
              "open a bash session".ljust(ITEM_TITLE_JUSTIFY),
            value: :open_shell
          },
          {
            name: "(edit_title)".ljust(ITEM_TITLE_JUSTIFY) +
              "#{menu.localized_name}".ljust(ITEM_TITLE_JUSTIFY) +
              "#{menu.class.name}(#{menu.id})".ljust(ITEM_TITLE_JUSTIFY),
            value: :edit_title
          }
        ] +
          menu.menu_items.select{|mi| mi.user?}.map{|mi| item_mapper.call(mi)} +
          menu.menu_items.select{|mi| mi.system?}.map{|mi| item_mapper.call(mi)} +
        [
          {
            name: "(create_item)".ljust(ITEM_TITLE_JUSTIFY) +
              "add new item to #{menu.localized_name}".ljust(ITEM_TITLE_JUSTIFY) +
              "#{Aro::Dom::MenuItem.name}(+)".ljust(ITEM_TITLE_JUSTIFY),
            value: :create_item
          }
        ]

        v = Aro::P.default_select(
          I18n.t("open_menu.edit_menu_localized_name", localized_name: menu.localized_name),
          options
        )

        case v.to_sym
        when :edit_title
          new_name = get_new_value_from_user(
            "rename #{menu.class} '#{menu.localized_name}'"
          )
          unless new_name.nil? ||
            new_name.empty? ||
            new_name.kind_of?(FalseClass)

            Aro::Dom::Locale.update_i18n_key(
              new_name,
              menu.uuid
            )
          else
            Aro::P.say("#{new_name.inspect} is invalid")
          end
        when :create_item
          create_menu_item(menu)
        when :back
          return
        when :toggle_run_mode
          Aro::Dom::Ma_ain.toggle_run_mode
          return
        when :open_shell
          if FDot::DISPLAY_MODES[:websockets] == FDot::Based::Interface.instance.display_mode
            Aro::P.say("cannot open bash from FDot::DISPLAY_MODES[:websockets] display mode!")
            Aro::P.say("bash must be run in FDot::DISPLAY_MODES[:terminal] display mode.")
            return
          end
          Aro::P.say("starting bash session for #{`whoami`.strip}")
          system(:bash.to_s)
        else
          design_menu_item(v, menu)
        end
      end

      def self.design_menu_item(menu_item_uuid = nil, menu)
        return create_menu_item(menu) if menu_item_uuid.nil?

        menu_item = menu.menu_items.find_by(uuid: menu_item_uuid)

        # action,class,value
        options = [
          {
            name: :back,
            value: :back
          },
          {
            name: "(edit_title)".ljust(ITEM_TITLE_JUSTIFY) +
              "#{menu_item.localized_name}".ljust(ITEM_TITLE_JUSTIFY) +
              "#{menu_item.class.name}(#{menu_item.id})".ljust(ITEM_TITLE_JUSTIFY),
            value: :edit_title
          },
          {
            name: "(edit_action)".ljust(ITEM_TITLE_JUSTIFY) +
              "#{menu_item.action_display_text}".ljust(ITEM_TITLE_JUSTIFY) +
              "Aro::Dom::MenuItem::Action(+)".ljust(ITEM_TITLE_JUSTIFY),
            value: :edit_action
          }
        ]

        v = Aro::P.default_select(
          I18n.t("open_menu.edit_menu_item_localized_name", localized_name: menu_item.localized_name),
          options
        )

        case v.to_sym
        when :edit_title
          new_name = get_new_value_from_user(
            "rename #{menu_item.class} '#{menu_item.localized_name}'"
          )
          unless new_name.nil? ||
            new_name.empty? ||
            new_name.kind_of?(FalseClass)

            Aro::Dom::Locale.update_i18n_key(
              new_name,
              menu_item.uuid,
              library_name: :menu_items
            )
          else
            Aro::P.say("#{new_name.inspect} is invalid")
          end
        when :edit_action
          design_action_for(menu_item)
        when :back
          return
        end
      end

      def self.edit_action_for(menu_item)
        action_name = menu_item.store.safe_get_key("action_name")&.to_sym

        raise "missing action!" if action_name.nil?

        options = [
          {
            name: :back,
            value: :back
          },
          {
            name: "(edit_type)".ljust(ITEM_TITLE_JUSTIFY) +
              "#{menu_item.action_storage_key}".ljust(ITEM_TITLE_JUSTIFY) +
              "#{Aro::Dom::Action.name}(#{action_name})".ljust(ITEM_TITLE_JUSTIFY),
            value: :edit_type
          },
          {
            name: "(edit_method)".ljust(ITEM_TITLE_JUSTIFY) +
              "#{menu_item.action_display_text}".ljust(ITEM_TITLE_JUSTIFY) +
              "Aro::Dom::MenuItem::Action(#{action_name})".ljust(ITEM_TITLE_JUSTIFY),
            value: :edit_method
          }
        ]
        v = Aro::P.default_select(
          I18n.t("open_menu.edit_action_for_menu_item", localized_name: menu_item.localized_name, action_name: action_name),
          options
        )

        case v.to_sym
        when :edit_type
          design_action_for(menu_item, overwrite: true)
        when :edit_method
          # todo: case when for oss_om_entry types here
          Aro::Dom::Oss_OpenMenu.create_exec_oss_om_entry_for(menu_item)
        end
      end

      def self.design_action_for(menu_item, overwrite: false)
        return if menu_item.nil?
        return edit_action_for(menu_item) if menu_item.actionable? && !overwrite

        # action,class,value
        options = [
          {
            name: :back,
            value: :back
          }
        ] + Aro::Dom::Action::TYPES.keys.map{|k|
          {
            name: "(#{k})".ljust(ITEM_TITLE_JUSTIFY) +
              "#{menu_item.localized_name}".ljust(ITEM_TITLE_JUSTIFY) +
              "#{menu_item.class.name}(#{menu_item.id})".ljust(ITEM_TITLE_JUSTIFY),
            value: k
          }
        }

        v = Aro::P.default_select(
          I18n.t("open_menu.design_action_for_menu_item", localized_name: menu_item.localized_name),
          options
        )

        case v.to_sym
        when :back
          return
        else
          Aro::Dom::Action.create(v, menu_item)
        end
      end

      def self.design_plugin_for(chapter_menu_item)
        action_data = chapter_menu_item.store.safe_get_key("action_data") || {}
        raise "missing action data for #{chapter_menu_item.inspect}!" if action_data.nil? ||
          !action_data.kind_of?(Hash)

        action_data = ensure_action_data_oss_om_type_exists!(action_data)

        return design_schema_for(chapter_menu_item) if action_data["oss_om_type"].to_s == :key_value_store.to_s
        return design_json_schema_for(chapter_menu_item) if action_data["oss_om_type"].to_s == :json_store.to_s

        plugin_file_path = Aro::Dom::Plugins.choose_plugin

        return if plugin_file_path == false

        raise "missing plugin! #{plugin_file_path}" unless ::File.exist?(plugin_file_path)

        new_action_data = {
          plugin_file_path: plugin_file_path,
          oss_om_type: action_data["oss_om_type"].to_s
        }
        Aro::P.say("enabled #{plugin_file_path} plugin.")
        puts JSON.pretty_generate(new_action_data)
        chapter_menu_item.aro_file.write!({
          action_data: new_action_data
        })
      end

      def self.design_json_schema_for(chapter_menu_item)
        action_data = chapter_menu_item.store.safe_get_key("action_data") || {}
        raise "missing action data for #{chapter_menu_item.inspect}!" if action_data.nil? ||
          !action_data.kind_of?(Hash)

        action_data = ensure_action_data_oss_om_type_exists!(action_data)
        return design_plugin_for(chapter_menu_item) if action_data["oss_om_type"].to_s == :plugin.to_s
        return design_schema_for(chapter_menu_item) if action_data["oss_om_type"].to_s == :key_value_store.to_s
        action_data_copy = action_data.dup
        loop do
          options = [
            {name: :back, value: :back},
            {name: "new_key(+)", value: :new_key}
          ] + action_data_copy.keys.map{|k|
            value_display = action_data_copy[k].to_s
            value_display = value_display.length > 5 ? value_display[0..5] + "..." : value_display
            {name: "#{k}(#{value_display})", value: k}
          } + [
            {name: :save, value: :save}
          ]

          selected_option = Aro::P.default_select(
            I18n.t("open_menu.design_json_schema_for", localized_name: chapter_menu_item.localized_name),
            options
          )

          case selected_option.to_sym
          when :back
            confirmed = true
            if action_data_copy.any?{|k, v| action_data[k] != v} ||
              (action_data_copy.keys & action_data.keys).count != action_data.keys.count
              confirmed = get_new_value_from_user(
                "unsaved changes exist. leave schema designer?",
                "press enter to confirm ('n' to cancel):"
              ).nil?
            end
            break if confirmed
          when :save
            action_data_copy[:oss_om_type.to_s] = action_data["oss_om_type"].to_s
            chapter_menu_item.aro_file.write!({
              action_data: action_data_copy
            })
            break
          when :new_key
            # create new key
            new_key = get_new_value_from_user("enter new key: ")
            next if new_key.nil?
            new_key = new_key.strip.gsub(/[\n\W]/, "_")
            if action_data_copy.keys.include?(new_key)
              # confirm overwrite?
              confirm_overwrite = get_new_value_from_user(
                "key #{new_key} already exists.",
                "press enter to confirm ('n' to cancel):"
              )
              unless confirm_overwrite.nil?
                Aro::P.say("user cancelled")
                next
              end
            end
            
            selected_data_type = Aro::P.default_select(
              I18n.t("open_menu.design_json_schema_new_key", localized_name: new_key),
              [{name: :cancel, value: :cancel}] + [
                :boolean,
                :number,
                :string,
                :hash,
                :array
              ].map{|k| {name: k, value: k}}
            )

            next if selected_data_type == :cancel

            new_value = nil
            case selected_data_type
            when :boolean
              new_value = true
              new_value = Aro::P.default_select(
                "new_value is set to #{new_value}",
                [{name: :toggle, value: :toggle}, {name: :keep, value: :keep}]
              ) == :keep
            when :number
              while !new_value.kind_of?(Numeric)
                new_value = get_new_value_from_user(
                  "enter new #{selected_data_type} value for #{selected_option}:",
                )
                if !new_value.kind_of?(Numeric)
                  Aro::P.say("#{new_value} is invalid! expected numeric value.")
                  new_value = nil
                end
              end
            when :string
              new_value = get_new_value_from_user(
                "enter new #{selected_data_type} value for #{selected_option}:",
              )
            when :hash
              new_value = {}
            when :array
              new_value = []
            end
            action_data_copy[new_key] = new_value
            Aro::P.say("set #{new_key} to #{action_data_copy[new_key]}")
          else
            # todo:
            # Aro::P.say("todo: edit selected key #{selected_option}")
            # case action_data_copy[selected_option]&.class
            # when TrueClass, FalseClass:
            # when Numeric:
            # when String:
            # when Hash:
            # when Array:
            # end
          end
        end

      end

      def self.design_schema_for(chapter_menu_item)
        action_data = chapter_menu_item.store.safe_get_key("action_data") || {}
        raise "missing action data for #{chapter_menu_item.inspect}!" if action_data.nil? ||
          !action_data.kind_of?(Hash)

        action_data = ensure_action_data_oss_om_type_exists!(action_data)

        return design_plugin_for(chapter_menu_item) if action_data["oss_om_type"].to_s == :plugin.to_s
        return design_json_schema_for(chapter_menu_item) if action_data["oss_om_type"].to_s == :json_store.to_s

        action_data_copy = action_data.except(:oss_om_type.to_s).dup
        loop do
          options = [
            {name: :back, value: :back},
            {name: "new_key(+)", value: :new_key}
          ] + action_data_copy.map{|k, v|
            {name: "#{k}(#{v})", value: k}
          } + [
            {name: :save, value: :save},
          ]

          selected_option = Aro::P.default_select(
            I18n.t("open_menu.design_schema_for", localized_name: chapter_menu_item.localized_name),
            options
          )

          case selected_option.to_sym
          when :back
            confirmed = true
            if action_data_copy.any?{|k, v| action_data[k] != v} ||
              (action_data_copy.keys & action_data.keys).count != action_data.keys.count
              confirmed = get_new_value_from_user(
                "unsaved changes exist. leave schema designer?",
                "press enter to confirm ('n' to cancel):"
              ).nil?
            end
            break if confirmed
          when :save
            action_data_copy[:oss_om_type.to_s] = action_data["oss_om_type"].to_s
            chapter_menu_item.aro_file.write!({
              action_data: action_data_copy
            })
            break
          when :new_key
            # create new key
            new_key = get_new_value_from_user("enter new key: ")
            next if new_key.nil?
            if action_data_copy.keys.include?(new_key)
              # confirm overwrite?
              confirm_overwrite = get_new_value_from_user(
                "key #{new_key} already exists.",
                "press enter to confirm ('n' to cancel):"
              )
              unless confirm_overwrite.nil?
                Aro::P.say("user cancelled")
                next
              end
            end
            action_data_copy[new_key] = get_new_value_from_user(
              "enter new value for #{new_key}:",
            )
            Aro::P.say("set #{new_key} to #{action_data_copy[new_key]}")
          else
            # edit selected key
            action_data_copy[selected_option] = get_new_value_from_user(
              "enter new value for #{selected_option}:",
            )
            Aro::P.say("set #{selected_option} to #{action_data_copy[selected_option]}")
          end
        end

        Aro::Dom::Ma_ain.navigate_to!(chapter_menu_item.menu)
      end

      def self.get_new_value_from_user(ask_text, prompt_text_override = nil)
        Aro::P.say(__method__)
        new_val = nil
        user_cancelled = false
        while new_val.nil? && !user_cancelled
          Aro::P.say(ask_text)
          puts "\n"
          new_val = Aro::Prompt.ask(prompt_text_override || I18n.t("open_menu.get_new_value_from_user"))

          puts "#{self.class.name} got new_val: #{new_val}"
          user_cancelled = new_val.nil? || new_val.empty?
          new_val = nil if user_cancelled
        end

        return nil if user_cancelled
        return new_val
      end

      private

      def self.ensure_action_data_oss_om_type_exists!(data)
        unless data.keys.include?(:oss_om_type.to_s)
          # ensure oss_om_type is set
          options = [
            {name: :key_value_store, value: :key_value_store},
            {name: :plugin, value: :plugin},
            {name: :json_store, value: :json_store}
          ]

          data["oss_om_type"] = Aro::P.default_select(
            "select chapter schema oss_om_type: ",
            options
          ).to_s
        end

        data
      end

    end
  end
end
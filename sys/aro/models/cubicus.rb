# frozen_string_literal: true

=begin

  cubicus.rb

  aro dom cubicus menu.

  by i2097i

=end

require_relative "./menu"

class Aro::Dom::Cubicus < Aro::Dom::Menu

  EXEC_METHODS = [
    # ...
  ]

  def generate_open_system!
    return unless is_menu_named?(:open_system) &&
      menu_items.empty?

    [:create_glyph].each{|k|
      i = generate_new_item(k, for_type: :system)

      i.aro_file.write!(
        Aro::Dom::Store.build_exec_oss_om_params!(
          k,
          Aro::Dom::Glyph,
          "#{k}!",
          [i.uuid],
          {}
        )
      )
    }
  end

  def open_system_action_data
    Aro::Dom::Oss_OpenSystem.instance.get_menu_item&.open_system_action_data
  end

  def update_open_system_with!(data = {})
    # todo: validations here
    # currently done in projector

    raise "invalid open_system_data! data=(#{data})" unless Aro::Dom::Projector.valid_open_system_space_data?(data)
    data["menu_uuid"] = self.uuid
    write_open_system!(data)
  end

  private

  def write_open_system!(data)
    Aro::Dom::Oss_OpenSystem.instance.get_menu_item.aro_file.write!({"action_data": data || {}})
  end
end

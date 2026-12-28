# frozen_string_literal: true

require 'spec_helper'

describe Prawn::Encoding::WinAnsi do
  it 'maps WinAnsi byte 159 (0x9F) to Ydieresis' do
    expect(described_class::CHARACTERS[159]).to eq('Ydieresis')
  end

  it 'maps WinAnsi byte 255 (0xFF) to ydieresis' do
    expect(described_class::CHARACTERS[255]).to eq('ydieresis')
  end
end

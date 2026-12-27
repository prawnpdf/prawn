# frozen_string_literal: true

require 'spec_helper'

describe Prawn::Images, '#image_color_space' do
  let(:pdf) { create_pdf }
  let(:reader) { PDF::Reader.new(StringIO.new(pdf.render)) }
  let(:images) { reader.pages.first.xobjects.values }
  let(:space) { images.first.hash[:ColorSpace] }

  # Reuse the RGB profile shipped with the PNG fixture for both formats.
  let(:profile) do
    offset = png.index('iCCP')
    length = png.byteslice(offset - 4, 4).unpack1('N')
    chunk = png.byteslice(offset + 4, length)
    Zlib::Inflate.inflate(chunk.byteslice(chunk.index("\0") + 2..))
  end

  def image_data(name)
    File.binread("#{Prawn::DATADIR}/images/#{name}")
  end

  def jpg
    image_data('pigs.jpg')
  end

  def png
    image_data('ruport.png')
  end

  def insert_chunk(data, type, chunk)
    data.dup.insert(
      33, # after the PNG signature and IHDR
      [chunk.bytesize].pack('N') + type + chunk +
        [Zlib.crc32(type + chunk)].pack('N'),
    )
  end

  def with_iccp(data)
    insert_chunk(data, 'iCCP', "RGB\0\0#{Zlib.deflate(profile)}")
  end

  def app2(bytes, index = 1, count = 1)
    body = "ICC_PROFILE\0".b + [index, count].pack('CC') + bytes
    [0xffe2, body.bytesize + 2].pack('nn') + body
  end

  def embed(data)
    pdf.image(StringIO.new(data), width: 36)
  end

  def expect_rgb_profile(color_space)
    expect(color_space).to be_an(Array)
    expect(color_space.first).to eq(:ICCBased)
    stream = reader.objects.deref(color_space.last)
    expect(stream.hash).to include(N: 3, Alternate: :DeviceRGB)
    expect(stream.unfiltered_data).to eq(profile)
  end

  it 'writes the PNG profile as a separate ICCBased stream' do
    embed(png)
    expect_rgb_profile(space)
  end

  it 'reassembles numbered JPEG segments without changing the DCT data' do
    parts = app2(profile.byteslice(500..), 2, 2) +
      app2(profile.byteslice(0, 500), 1, 2)
    data = jpg.dup.insert(2, parts)
    embed(data)
    expect_rgb_profile(space)
    expect(images.first.data).to eq(data)
  end

  it 'finds JPEG profiles after the frame header and before the first scan' do
    embed(jpg.dup.insert(jpg.index("\xff\xda".b), app2(profile)))
    expect_rgb_profile(space)
  end

  it 'shares a profile stream between different images in one document' do
    embed(png)
    embed(jpg.dup.insert(2, app2(profile)))
    expect_rgb_profile(space)
    expect(images.last.hash[:ColorSpace]).to eq(space)
  end

  it 'retains the CMYK decode array even when using a profile' do
    # Only the header is needed to test the PDF dictionary.
    cmyk = profile.dup
    cmyk[16, 4] = 'CMYK'
    embed(image_data('fractal.jpg').insert(2, app2(cmyk)))
    expect(space.first).to eq(:ICCBased)
    stream = reader.objects.deref(space.last)
    expect(stream.hash).to include(N: 4, Alternate: :DeviceCMYK)
    expect(images.first.hash[:Decode]).to eq([1, 0] * 4)
  end

  it 'uses the profile for the RGB palette, not the single-channel indices' do
    embed(with_iccp(image_data('indexed_color.png')))
    expect(space.first).to eq(:Indexed)
    expect_rgb_profile(space[1])
  end

  it 'does not treat a suggested palette on a truecolour PNG as indexed' do
    suggested = insert_chunk(image_data('dice.png'), 'PLTE', "\0\0\0")
    embed(with_iccp(suggested))
    expect_rgb_profile(space)
  end

  it 'leaves the alpha mask in DeviceGray' do
    embed(with_iccp(image_data('dice.png')))
    expect_rgb_profile(space)
    mask = reader.objects.deref(images.first.hash[:SMask])
    expect(mask.hash[:ColorSpace]).to eq(:DeviceGray)
  end

  it 'does not use an RGB profile for a greyscale PNG' do
    embed(image_data('ruport_type0.png'))
    expect(space).to eq(:DeviceGray)
  end

  it 'skips a profile that would grow beyond the metadata limit' do
    stub_const('Prawn::Images::PNG::MAX_ICC_SIZE', profile.bytesize - 1)
    embed(png)
    expect(space).to eq(:DeviceRGB)
  end

  it 'falls back for truncated or incompatible ICC headers' do
    [profile.chop, profile.sub('acsp', 'none'), profile.sub('mntr', 'link')].each do |bytes|
      embed(jpg.dup.insert(2, app2(bytes)))
    end
    expect(images.map { |img| img.hash[:ColorSpace] }).to eq([:DeviceRGB] * 3)
  end

  it 'retains the device space for broken or unsupported PNG profiles' do
    original = image_data('ruport_transparent.png')
    compressed = Zlib.deflate(profile)
    [
      "RGB\0\0oops",
      "RGB\0\0#{compressed.chop}",
      "RGB\0\1#{compressed}",
      "RGB\0\0#{Zlib.deflate('invalid')}",
    ].each do |chunk|
      embed(insert_chunk(original, 'iCCP', chunk))
    end
    expect(images.map { |img| img.hash[:ColorSpace] }).to eq([:DeviceRGB] * 4)
  end

  it 'rejects duplicate, missing or inconsistent JPEG profile segments' do
    first = app2(profile, 1, 2)
    [first, app2(profile) * 2, first + app2('', 2, 3), app2(profile, 0)].each do |parts|
      embed(jpg.dup.insert(2, parts))
    end
    expect(images.map { |img| img.hash[:ColorSpace] }).to eq([:DeviceRGB] * 4)
  end
end

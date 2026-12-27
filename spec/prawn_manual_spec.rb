# frozen_string_literal: true

require 'spec_helper'
require 'digest/sha2'

# Git-sourced pdf-core (CI +edge matrix) builds a different manual PDF than
# the released gem. See Gemfile.local in .github/workflows/ci.yml.
EDGE_PDF_CORE = Gem::Specification.find_by_name('pdf-core').full_gem_path.include?('/bundler/gems/')

MANUAL_HASH =
  if EDGE_PDF_CORE
    case RUBY_ENGINE
    when 'ruby'
      'ea622f8847c75ed7392315d78ee11cb6e6f20abd81da641ab4edfe2d84ff6074a74a453f8fc9964619da731c1e52b503b2966ec7eceb94e2f5f491a1ce638cc7'
    when 'jruby'
      '41e789282438b1d7842be406aac5cb5c4af2002dec44765a9d7b91ed5f6c2ac4725f79d51a8b46bafe1406b62d0c94333429c31389f729e19d54be3840a484c5'
    end
  else
    case RUBY_ENGINE
    when 'ruby'
      'd0ba2a54a54469e4edc3d4dbe01edd5b8218baa1aab863a7ba010b81cba2f497886b92f5cf5c0f6076c03d51354ff694dcde84efd0ce89b5f52233f796c1e3cb'
    when 'jruby'
      'c53b115cb0250becb628671976d51125a3c0bc9234aeb61054aeca38033bd9a9f75062029db6cb28442ff4215eadff4d912cfae46f9b88f56506031f534c276b'
    end
  end

RSpec.describe Prawn do
  describe 'manual' do
    # JRuby's zlib is a bit quirky. It sometimes produces different output to
    # libzlib (used by MRI). It's still a proper deflate stream and can be
    # decompressed just fine but for whatever reason compressin produses
    # different output.
    #
    # See: https://github.com/jruby/jruby/issues/4244
    it 'contains no unexpected changes' do
      ENV['CI'] ||= 'true'

      manual_path = File.expand_path('../manual/manual.rb', __dir__)
      manual = eval(File.read(manual_path), TOPLEVEL_BINDING, manual_path) # rubocop: disable Security/Eval
      s = manual.generate

      hash = Digest::SHA512.hexdigest(s)

      expect(hash).to eq MANUAL_HASH
    end
  end
end

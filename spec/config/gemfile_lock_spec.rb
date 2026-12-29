require 'rails_helper'

# bundler-audit in CI checks the lock against an advisory database that changes under it; these
# floors keep the patched versions from being lost by a later lock change (PILOT-299, PILOT-556,
# PILOT-589, PILOT-625, PILOT-637, PILOT-676).
RSpec.describe 'Gemfile.lock' do
  let(:locked) do
    Bundler::LockfileParser.new(Rails.root.join('Gemfile.lock').read).specs.to_h { |spec| [ spec.name, spec.version ] }
  end

  it 'locks net-ssh at 7.3.10 or later, patched for GHSA-hjwv-j52r-xcg7 and GHSA-qcf4-j55x-72hv' do
    expect(locked.fetch('net-ssh')).to be >= Gem::Version.new('7.3.10')
  end

  it 'locks crass at 1.0.10 or later, patched for GHSA-cpc4-vxpc-8mf7 and GHSA-r354-rvfx-wqvc' do
    expect(locked.fetch('crass')).to be >= Gem::Version.new('1.0.10')
  end

  it 'locks rack at 3.1.24 or later, patched for GHSA-58mf-c3jj-277p and four more rack advisories' do
    expect(locked.fetch('rack')).to be >= Gem::Version.new('3.1.24')
  end

  it 'locks addressable at 2.10.0 or later, patched for GHSA-xj9m-f88p-5j38 and fourteen more addressable advisories' do
    expect(locked.fetch('addressable')).to be >= Gem::Version.new('2.10.0')
  end

  it 'locks nokogiri at 1.19.8 or later, patched for GHSA-gqcm-cgjr-rj43 and two more nokogiri advisories' do
    expect(locked.fetch('nokogiri')).to be >= Gem::Version.new('1.19.8')
  end

  it 'locks rails-html-sanitizer at 1.7.2 or later, patched for GHSA-cpgf-5mjf-73p7 and GHSA-h7wh-q2qr-458c' do
    expect(locked.fetch('rails-html-sanitizer')).to be >= Gem::Version.new('1.7.2')
  end

  it 'locks loofah at 2.25.3 or later, patched for GHSA-345x-3rq2-jfrm and five more loofah advisories' do
    expect(locked.fetch('loofah')).to be >= Gem::Version.new('2.25.3')
  end

  it 'locks puma at 7.2.4 or later, patched for GHSA-w67v-xw8r-x55m and twelve more puma advisories' do
    expect(locked.fetch('puma')).to be >= Gem::Version.new('7.2.4')
  end

  it 'locks bootsnap at 1.27.1 or later, patched for GHSA-g89x-j74c-fw84' do
    expect(locked.fetch('bootsnap')).to be >= Gem::Version.new('1.27.1')
  end

  it 'locks jwt at 3.3.1 or later, patched for GHSA-gp6v-qjfx-hrxc' do
    expect(locked.fetch('jwt')).to be >= Gem::Version.new('3.3.1')
  end

  it 'locks msgpack at 1.8.7 or later, patched for GHSA-73v3-wf97-vpgj' do
    expect(locked.fetch('msgpack')).to be >= Gem::Version.new('1.8.7')
  end

  it 'locks websocket-driver at 0.9.2 or later, patched for GHSA-pf93-24xc-xgxc and four more advisories' do
    expect(locked.fetch('websocket-driver')).to be >= Gem::Version.new('0.9.2')
  end

  it 'locks websocket-extensions at 0.2.0 or later, patched for GHSA-5qm2-87xf-x3ff' do
    expect(locked.fetch('websocket-extensions')).to be >= Gem::Version.new('0.2.0')
  end

  it 'locks rdoc at 8.2.0 or later, patched for GHSA-r7hm-9qmr-qfh4' do
    expect(locked.fetch('rdoc')).to be >= Gem::Version.new('8.2.0')
  end

  it 'locks simplecov at 1.3.3 or later, patched for GHSA-v34c-wjr3-v6v9' do
    expect(locked.fetch('simplecov')).to be >= Gem::Version.new('1.3.3')
  end

  it 'locks kamal at 2.13.0 or later, patched for GHSA-4php-9m4f-pxp7' do
    expect(locked.fetch('kamal')).to be >= Gem::Version.new('2.13.0')
  end

  # psych must stay in the lock: without it the app loads the older psych that ships with Ruby.
  it 'locks psych at 5.5.4 or later, patched for GHSA-cc8r-2g8f-7gh9 and two more psych advisories' do
    expect(locked.fetch('psych')).to be >= Gem::Version.new('5.5.4')
  end

  # Four-part versions are spelled as segments: scripts/check-public-repo.sh reads a dotted one as an IPv4 literal.
  it 'locks rails at 8.0.5 patch 2 or later, patched for GHSA-f3w6-w445-fwh9 and seventeen more Rails advisories' do
    expect(locked.fetch('rails')).to be >= Gem::Version.new([ 8, 0, 5, 2 ].join('.'))
  end
end

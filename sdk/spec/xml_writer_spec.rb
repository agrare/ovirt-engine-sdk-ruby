#
# Copyright (c) 2015-2016 Red Hat, Inc.
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#   http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.
#

require 'open3'
require 'rbconfig'

describe SDK::XmlWriter do
  describe '.write_element' do
    context 'given name and value' do
      it 'writes the expected XML' do
        writer = SDK::XmlWriter.new
        writer.write_element('value', 'myvalue')
        expect(writer.string).to eql('<value>myvalue</value>')
        writer.close
      end
    end
  end

  # When Nokogiri is loaded it calls xmlMemSetup, replacing the libxml2 allocator with Ruby's xmalloc/xfree. With
  # libxml2 >= 2.13 (for example libxml2.so.16 in Ubuntu 26.04) closing a writer that was created via
  # xmlOutputBufferCreate* then calls xmlFree on memory that wasn't allocated by Ruby, which crashes the process with
  # SIGSEGV. A segfault can't be rescued, so the scenario is run in a separate process.
  describe '.close' do
    context 'when Nokogiri has replaced the libxml2 allocator' do
      let(:script) do
        <<~RUBY
          require 'nokogiri'
          require 'ovirtsdk4'

          10.times do
            writer = OvirtSDK4::XmlWriter.new
            writer.write_element('value', 'myvalue')
            writer.string
            writer.close
          end
        RUBY
      end

      it 'does not crash the process' do
        begin
          require 'nokogiri'
        rescue LoadError
          skip 'Nokogiri is not installed'
        end

        lib = File.expand_path('../lib', __dir__)
        _, stderr, status = Open3.capture3(RbConfig.ruby, "-I#{lib}", '-e', script)

        expect(status.signaled?).to be(false), "Process was killed by signal #{status.termsig}:\n#{stderr}"
        expect(status.success?).to be(true), stderr
      end
    end
  end
end

task :test do
  require_relative './test/evaluator_test'
end

task :install, [:prefix] do |t, args|
  prefix = args[:prefix]
  if prefix
    bin_dir="#{prefix}/bin"
    install_dir="#{prefix}/share/ruby/rpn32768"
    FileUtils.mkdir_p(bin_dir)
    FileUtils.mkdir_p(install_dir)
    File.open("#{bin_dir}/rpn", 'w') do |wrapper_target|
      IO.readlines('src/sh/rpn').each do |wrapper_line|
        if wrapper_line.start_with?('install_dir=')
          wrapper_target.puts("install_dir=\"#{install_dir}\"")
        else
          wrapper_target.puts(wrapper_line)
        end
      end
      wrapper_target.chmod(0755)
    end
    FileUtils.copy_entry('src/ruby', install_dir)
    FileUtils.cp('rpn32768help.txt', install_dir)
  else
    puts "Usage: rake install[PREFIX]"
    puts "e.g. if PREFIX is /usr/local, installs to /usr/local/share/ruby"
    puts "and puts the wrapper script in /usr/local/bin"
  end
end

desc 'Bundle Ruby sources, rlwrap support, and help text into a single executable file'
task :bundle, [:output] do |t, args|
  output = args[:output] || 'rpn'
  out_dir = File.dirname(output)
  FileUtils.mkdir_p(out_dir) unless out_dir == '.'

  exceptions = File.read('src/ruby/librpn32768/exceptions.rb')
  operations = File.read('src/ruby/librpn32768/operations.rb')
  librpn = File.read('src/ruby/librpn32768.rb')
    .gsub(/^\s*require_relative\s+['"]librpn32768\/(?:exceptions|operations)['"]\s*\r?\n/, '')
  main = File.read('src/ruby/rpn32768.rb')
    .sub(/^\s*require\s+['"]librpn32768['"]\s*\r?\n/, '')
    .sub(/^#!.*?\r?\n/, '')
  help_text = File.read('rpn32768help.txt')

  # Create a header containing the shebang and licence
  header = "#!/usr/bin/env ruby\n\n"
  File.open('LICENSE', 'r') do |file|
    file.each_line(chomp: true) do |line|
      header << "# #{line}\n"
    end
  end

  rlwrap_bootstrap = <<-'RUBY'
# Re-exec under rlwrap when running interactively, matching src/sh/rpn
if ARGV.empty? && STDIN.tty? && File.executable?($0) && ENV['RPN32768_RLWRAPPED'] != '1'
  rlwrap = ENV['PATH'].to_s.split(File::PATH_SEPARATOR)
    .map { |dir| File.join(dir, 'rlwrap') }
    .find { |path| File.executable?(path) && !File.directory?(path) }
  if rlwrap
    state_home = ENV['XDG_STATE_HOME']
    state_home = File.join(Dir.home, '.local', 'state') if state_home.nil? || state_home.empty?
    ENV['RLWRAP_HOME'] = File.join(state_home, 'rpn32768')
    ENV['RPN32768_RLWRAPPED'] = '1'
    exec(rlwrap, '-C', 'rpn32768', $0)
  end
end
  RUBY

  entry_marker = '# Entry point'
  body = main.sub(entry_marker, "#{rlwrap_bootstrap}\n#{entry_marker}")

  File.open(output, 'w') do |f|
    f.write(header)
    f.write("\n")
    f.write(exceptions)
    f.write("\n\n")
    f.write(operations)
    f.write("\n\n")
    f.write(librpn)
    f.write("\n\n")
    f.write(body)
    f.write("\n__END__\n")
    f.write(help_text)
  end
  File.chmod(0755, output)
  puts "Wrote standalone bundle to #{output}"
end
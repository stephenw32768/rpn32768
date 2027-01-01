#!/usr/bin/ruby

#
# Command-line RPN calculator
# Copyright (c) 2007-2027 Stephen Williams
# SPDX-License-Identifier: BSD-3-Clause
#

require 'librpn32768'

STRIP_COMMENT = /^([^#]*)/ ;# regex stripping anything after a hash mark

# Parses the contents of a file into an array of arguments
def parse_file(file)
  arr = []

  file.each_line do |line|
    line = STRIP_COMMENT.match(line)[1]
    arr.concat(line.split)
  end

  arr
end


include RPN32768


# Runs the evaluator interactively
def interactive(rpn)

  STDERR.print("rpn> ")
  STDIN.each_line do |line|
    printed = false
    begin
      rpn.eval(STRIP_COMMENT.match(line)[1]) do |x|
        if x.is_a?(String) && x.end_with?("\n")
          puts(x)
        else
          print("#{RPN32768.format_number(x)} ")
        end
        printed = true
      end
    rescue RPNException => ex
      STDERR.puts(ex.message)
    end
    puts if printed
    STDERR.print("rpn> ")
  end
end


# Entry point
begin

  if ARGV.size > 0
    sequence = ARGV
  elsif !STDIN.tty?
    sequence = parse_file(STDIN)
  else
    sequence = nil
  end

  rpn = Evaluator.new
  if sequence
    rpn.eval(sequence) do |result|
      puts(RPN32768.format_number(result))
    end
  else
    interactive(rpn)
  end

  # print anything left on the stack
  while rpn.stack.size > 0
    puts(RPN32768.format_number(rpn.stack.pop))
  end

rescue RPNException => ex
  STDERR.puts(ex.message)
  exit(1)
end

#
# Tests for RPN evaluator
#
# Copyright (c) 2007-2027 Stephen Williams
# 
# Redistribution and use in source and binary forms, with or without
# modification, are permitted provided that the following conditions are met:
# 
# 1. Redistributions of source code must retain the above copyright notice, this
#    list of conditions and the following disclaimer.
# 
# 2. Redistributions in binary form must reproduce the above copyright notice,
#    this list of conditions and the following disclaimer in the documentation
#    and/or other materials provided with the distribution.
# 
# 3. Neither the name of the copyright holder nor the names of its
#    contributors may be used to endorse or promote products derived from
#    this software without specific prior written permission.
# 
# THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS"
# AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE
# IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE
# DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT HOLDER OR CONTRIBUTORS BE LIABLE
# FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL
# DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR
# SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER
# CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY,
# OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE
# OF THIS SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
#

require 'bigdecimal'
require 'test/unit'
require_relative '../src/ruby/librpn32768'

class EvaluatorTest < Test::Unit::TestCase

  include RPN32768

  def test_stack_push_integer
    rpn = Evaluator.new
    rpn.eval("32768")
    assert_equal [32768], rpn.stack
  end

  def test_stack_push_float
    rpn = Evaluator.new
    rpn.eval("3276.8")
    assert_equal [3276.8], rpn.stack
  end

  def test_stack_exchange
    rpn = Evaluator.new
    rpn.eval("32768 xchg")
    assert_equal [], rpn.stack
    assert_equal [32768], rpn.secondary_stack
  end

  def test_heap_store_load
    rpn = Evaluator.new
    rpn.eval("32768 0store 47 0load")
    assert_equal  [47, 32768], rpn.stack
  end

  def test_stack_is_returned
    rpn = Evaluator.new
    assert_equal [1, 2, 3], rpn.eval("1 2 3")
  end

  def test_alias
    rpn = Evaluator.new
    rpn.eval("def tau 2 pi * end")
    rpn.eval("tau")
    assert_equal  [2 * Math::PI], rpn.stack
  end

  def test_print_binary
    rpn = Evaluator.new
    rpn.eval("3 .b") do |result|
      assert_equal "0b11", result
    end
  end

  def test_format_number
    assert_equal "2.5", RPN32768.format_number(BigDecimal("2.5"))
    assert_equal "10000000000000000.01", RPN32768.format_number(BigDecimal("10000000000000000.01"))
    assert_equal "42", RPN32768.format_number(42)
  end

  def test_print_and_dump_stack_bigdecimal
    rpn = Evaluator.new
    printed = []
    rpn.eval("2.5 10000000000000000.01 .s .") do |result|
      printed << result
    end
    assert_equal "2.5 10000000000000000.01", printed[0]
    assert_instance_of BigDecimal, printed[1]
    assert_equal BigDecimal("10000000000000000.01"), printed[1]
  end

  def test_operator_addition
    rpn = Evaluator.new
    rpn.eval("1 2 +")
    assert_equal [3], rpn.stack
  end

  def test_no_floating_point_error
    rpn = Evaluator.new
    rpn.eval("1.09 3 * 4.49 9 * +")
    assert_equal [BigDecimal("43.68")], rpn.stack
    assert_instance_of BigDecimal, rpn.stack[0]
  end

  def test_operator_sqrt
    assert_equal [3.0], Evaluator.new.eval("9 sqrt")
    assert_raise(OperandOutOfRangeException) do
      Evaluator.new.eval("-5 sqrt")
    end
  end

  def test_operator_root
    assert_equal [10], Evaluator.new.eval("1000 3 root")
    assert_equal [2], Evaluator.new.eval("8 3 root")
    assert_equal [2], Evaluator.new.eval("16 4 root")
    assert_equal [10], Evaluator.new.eval("100 2 root")
    result = Evaluator.new.eval("2 3 root")
    assert_equal 1, result.size
    assert_instance_of BigDecimal, result[0]
    assert_in_delta 1.2599210498948732, result[0], 1e-12
    assert_raise(OperandOutOfRangeException) do
      Evaluator.new.eval("-5 2 root")
    end
  end

  def test_operator_domain_errors
    assert_raise(OperandOutOfRangeException) do
      Evaluator.new.eval("-1 log")
    end
    assert_raise(OperandOutOfRangeException) do
      Evaluator.new.eval("-1 ln")
    end
    assert_raise(OperandOutOfRangeException) do
      Evaluator.new.eval("2 asin")
    end
    assert_raise(OperandOutOfRangeException) do
      Evaluator.new.eval("-2 asin")
    end
    assert_raise(OperandOutOfRangeException) do
      Evaluator.new.eval("2 acos")
    end
    assert_raise(OperandOutOfRangeException) do
      Evaluator.new.eval("-2 acos")
    end
  end

  def test_operator_ftoc
    assert_equal [100], Evaluator.new.eval("212 ftoc")
    assert_equal [0], Evaluator.new.eval("32 ftoc")
    assert_equal [20], Evaluator.new.eval("68 ftoc")
    assert_equal [-40], Evaluator.new.eval("-40 ftoc")
    assert_equal [37.0], Evaluator.new.eval("98.6 ftoc")
    result = Evaluator.new.eval("100 ftoc")
    assert_equal 1, result.size
    assert_in_delta 37.77777777777778, result[0], 1e-12
  end

  def test_operator_ctof
    assert_equal [32], Evaluator.new.eval("0 ctof")
    assert_equal [212], Evaluator.new.eval("100 ctof")
    assert_equal [68], Evaluator.new.eval("20 ctof")
    assert_equal [-40], Evaluator.new.eval("-40 ctof")
    assert_equal [98.6], Evaluator.new.eval("37.0 ctof")
    assert_equal [98.6], Evaluator.new.eval("37 ctof")
  end

  def test_help
    rpn = Evaluator.new
    output = []
    rpn.eval("help") do |result|
      output << result
    end
    assert_not_empty output.filter{|s| s.match(/^sumall\s+Adds all the numbers on the stack\n$/)}
  end

  def test_help_full
    rpn = Evaluator.new
    output = []
    rpn.eval("help full") do |result|
      output << result
    end
    assert_not_empty output.filter{|s| s.match(/^\*\s+Multiplies two numbers\n$/)}
    assert_not_empty output.filter{|s| s.match(/^x\s+Multiplies two numbers\n$/)}
  end

  def test_help_op
    rpn = Evaluator.new
    output = []
    rpn.eval("help x") do |result|
      output << result
    end
    assert_equal ["Operator: *\n",
                  "Synonyms: x, *\n",
                  "Multiplies two numbers\n",
                  "\n",
                  "Pops two numbers from the stack, multiplies them, and pushes the result back\n",
                  "on the stack.\n",
                  "Example: 3 2 *\n",
                  "Result: 6\n"], output
  end
end
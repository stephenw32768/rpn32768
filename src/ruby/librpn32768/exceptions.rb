#
# RPN evaluator
# Copyright (c) 2007-2027 Stephen Williams
# SPDX-License-Identifier: BSD-3-Clause
#

module RPN32768
  # Things can go wrong...
  class RPNException < StandardError
  end
  class ParseException < RPNException
  end
  class OperandOutOfRangeException < RPNException
    def initialize(msg = 'operand out of range')
      super(msg)
    end
  end
end
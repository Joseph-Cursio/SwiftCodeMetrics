Feature: Which modules a module imports, and which import it

  In a package, a module that many others import is costly to change, and one that imports many is easily broken by
  them. The library counts both, over the modules that it is given. Instability is the part of these links that lead
  out of the module: 0 when it only is imported, and 1 when it only imports.

  Rule: A module's imports, and the modules that import it, are counted over the modules that are measured together

    Scenario: A package of three modules and their tests
      Given the module Core, whose file is:
        """swift
        import Foundation
        """
      And the module Network, whose file is:
        """swift
        import Foundation
        import Core
        """
      And the module App, whose file is:
        """swift
        import SwiftUI
        import Core
        import Network
        """
      And the test module CoreTests, whose file is:
        """swift
        import XCTest
        import Core
        """
      When the modules are measured together
      Then the modules are:
        | module    | imports | of the package | imported by | by tests | instability |
        | Core      | 1       | 0              | 2           | 1        | 0.0         |
        | Network   | 2       | 1              | 1           | 0        | 0.5         |
        | App       | 3       | 2              | 0           | 0        | 1.0         |
        | CoreTests | 2       | 1              | 0           | 0        | 1.0         |

  Rule: A module that passes on another one's contents links the two

    Scenario: A module that imports Network also gets Core, which Network re-exports
      Given the module Core, whose file is:
        """swift
        import Foundation
        """
      And the module Network, whose file is:
        """swift
        @_exported import Core
        """
      And the module App, whose file is:
        """swift
        import Network
        """
      When the modules are measured together
      Then the modules are:
        | module  | of the package | with re-exports | imported by | or through a re-export |
        | Core    | 0              | 0               | 1           | 2                      |
        | Network | 1              | 1               | 1           | 1                      |
        | App     | 1              | 2               | 0           | 0                      |

  Rule: A module with no links has no instability, rather than 0

    Scenario: A module by itself
      Given the module Alone, whose file is:
        """swift
        import Foundation
        """
      When the modules are measured together
      Then the modules are:
        | module | imports | of the package | imported by | instability |
        | Alone  | 1       | 0              | 0           | -           |

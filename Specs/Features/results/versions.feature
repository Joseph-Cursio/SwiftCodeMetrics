Feature: Which definitions a number was made with

  Numbers from two releases can be compared only if both count in the same way. So every result names the version of
  each definition. `complexityDefinition` and `couplingDefinition` change when a release would give a different number
  for the same code. The table of platform names has the version of the SDK that it was made from.

  Rule: Every result names the definitions that it was made with

    Scenario: The result for a module
      Given the Swift file:
        """swift
        func run() {}
        """
      When the module is measured
      Then the result names the versions:
        | library              | 0.3.2        |
        | swiftSyntax          | 603.0.2      |
        | complexityDefinition | complexity-1 |
        | couplingDefinition   | coupling-4   |
        | platformTable        | 27.2         |
        | swiftLintReference   | 0.65.1       |

    Scenario: The result for a file by itself names no table, because none was used
      Given the Swift file:
        """swift
        func run() {}
        """
      When the file is measured
      Then the result names the versions:
        | library              | 0.3.2        |
        | swiftSyntax          | 603.0.2      |
        | complexityDefinition | complexity-1 |
        | couplingDefinition   | coupling-4   |
        | platformTable        | -            |
        | swiftLintReference   | 0.65.1       |

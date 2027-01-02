Feature: What a function asks for

  A long list of parameters makes a function hard to call. The library counts them, and how many of them a caller can
  leave out, how many the function can change, and how many are closures.

  Rule: Every parameter counts once, and again under what it is

    Scenario: A function with a parameter of each kind
      Given the Swift file:
        """swift
        func plain(a: Int) {}
        func mixed(a: Int, b: Int = 1, c: Int..., d: inout Int, e: () -> Void, f: @escaping () -> Void) {}
        func none() {}
        """
      When the module is measured
      Then the functions are:
        | function              | parameters | with a default | variadic | inout | closures | escaping |
        | plain(a:)             | 1          | 0              | 0        | 0     | 0        | 0        |
        | mixed(a:b:c:d:e:f:)   | 6          | 1              | 1        | 1     | 2        | 1        |
        | none()                | 0          | 0              | 0        | 0     | 0        | 0        |

  Rule: A closure counts as one under any name that the module gives it

    Scenario: A parameter whose type is a name for a closure, declared in another file, is a closure
      Given the Swift file "Load.swift":
        """swift
        func load(then: Done, size: Size) {}
        """
      And the Swift file "Names.swift":
        """swift
        typealias Done = () -> Void
        typealias Size = Int
        """
      When the module is measured
      Then the functions are:
        | function         | parameters | closures |
        | load(then:size:) | 2          | 1        |

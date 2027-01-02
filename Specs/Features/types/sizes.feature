Feature: How large a type is

  A type's size says how to read its other numbers, because large types score high on nearly everything. The library
  counts a type with all its extensions in the module, in whatever files they are.

  Rule: A type's members are counted over all its extensions

    Scenario: A struct with an extension in another file
      Given the Swift file "Shop.swift":
        """swift
        struct Shop {
            var items: [String] = []
            let name: String
            init() { name = "Shop" }
            func add(_ item: String) { items.append(item) }
        }
        """
      And the Swift file "Shop+Text.swift":
        """swift
        extension Shop: CustomStringConvertible {
            var description: String { name }
            static func make() -> Shop { Shop() }
        }
        """
      When the module is measured
      Then the types are:
        | type | kind   | members | instance | static | stored properties | conforms to             |
        | Shop | struct | 4       | 3        | 1      | 2                 | CustomStringConvertible |

  Rule: An enum has cases, and a protocol has requirements

    Scenario: An enum and a protocol
      Given the Swift file:
        """swift
        enum Level { case low, high }
        protocol Store {
            associatedtype Item
            var count: Int { get }
            func add(_ item: Item)
        }
        """
      When the module is measured
      Then the types are:
        | type  | kind     | members | cases | requirements |
        | Level | enum     | 0       | 2     | -            |
        | Store | protocol | 2       | -     | 3            |

  Rule: A type's complexity is the sum of its functions'

    Scenario: Functions, getters and functions inside functions all count for the type
      Given the Swift file:
        """swift
        struct Shop {
            func open() { if a {} }
            var state: Int { a ? 1 : 2 }
            func close() {
                func lock() { for a in list { if a {} } }
            }
        }
        """
      When the module is measured
      Then the functions are:
        | function  | cognitive | decisions |
        | open()    | 1         | 1         |
        | state.get | 1         | 1         |
        | close()   | 0         | 0         |
        | lock()    | 3         | 2         |
      And the types are:
        | type | cognitive | decisions |
        | Shop | 5         | 4         |

    Scenario: A protocol has the sum of what its extensions do for the types that adopt it
      Given the Swift file:
        """swift
        protocol Store {}
        extension Store {
            func open() { if a {} }
        }
        struct Shop: Store {}
        """
      When the module is measured
      Then the types are:
        | type  | cognitive | decisions |
        | Store | 1         | 1         |
        | Shop  | 0         | 0         |

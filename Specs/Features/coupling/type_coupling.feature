Feature: Which types a type uses

  If `Shop` uses `Item`, a change to `Item` may break `Shop`. The library finds these pairs, called edges, inside one
  module. For each type it says how many others it uses, how many use it, and whether they go round in a circle.

  Types of other modules are counted only by name.

  Rule: A type uses another if it names it, whatever for, and that counts once

    Scenario: Named in a property, in a parameter and in a body, a type is used once
      Given the Swift file:
        """swift
        struct Item {}
        struct Shop {
            var items: [Item]
            func add(_ item: Item) { items.append(Item()) }
        }
        """
      When the module is measured
      Then the types use each other as follows:
        | from | to   | which is | named in                       |
        | Shop | Item | concrete | body, signature, storedProperty |
      And the types are:
        | type | uses | used by |
        | Item | 0    | 1       |
        | Shop | 1    | 0       |

    Scenario: A type that is only in an extension in another file is used too
      Given the Swift file "Shop.swift":
        """swift
        struct Shop {}
        """
      And the Swift file "Shop+Items.swift":
        """swift
        struct Item {}
        extension Shop {
            func sell(_ item: Item) {}
        }
        """
      When the module is measured
      Then the types use each other as follows:
        | from | to   | which is | named in  |
        | Shop | Item | concrete | signature |

    Scenario: A type doesn't use the types that are nested in it
      Given the Swift file:
        """swift
        struct Item {}
        struct Shop {
            struct Shelf {}
            var shelf: Shelf
            var item: Item
        }
        """
      When the module is measured
      Then the types use each other as follows:
        | from | to   | which is | named in       |
        | Shop | Item | concrete | storedProperty |

  Rule: A type that isn't named isn't found, so a type may use more others than its number says

    Scenario: A type that the compiler works out from a call is missed
      Given the Swift file:
        """swift
        struct Item {}
        func make() -> Item { Item() }
        struct Named {
            func run() { let item: Item = make() }
        }
        struct Unnamed {
            func run() { let item = make() }
        }
        """
      When the module is measured
      Then the types use each other as follows:
        | from  | to   | which is | named in |
        | Named | Item | concrete | body     |

  Rule: An edge says what it leads to: a protocol, a view, an enum that only holds functions, or anything else

    Scenario: A view that uses one of each
      Given the Swift file:
        """swift
        import SwiftUI
        protocol Store {}
        struct Row: View { var body: some View { Text("Row") } }
        enum Format { static func price() -> String { "1" } }
        struct Item {}
        struct Page: View {
            let store: any Store
            let item: Item
            var body: some View { Row(); Text(Format.price()) }
        }
        """
      When the module is measured
      Then the types use each other as follows:
        | from | to     | which is  | named in       |
        | Page | Format | namespace | body           |
        | Page | Item   | concrete  | storedProperty |
        | Page | Row    | view      | body           |
        | Page | Store  | protocol  | storedProperty |

  Rule: Types that use each other in a circle are listed together

    Scenario: Three types that go round
      Given the Swift file:
        """swift
        class Shop { var clerk: Clerk? }
        class Clerk { var till: Till? }
        class Till { var shop: Shop? }
        class Street { var shop: Shop? }
        """
      When the module is measured
      Then the circles of types are:
        | Clerk, Shop, Till |

    Scenario: Without the way back there is no circle
      Given the Swift file:
        """swift
        class Shop { var clerk: Clerk? }
        class Clerk { var till: Till? }
        class Till {}
        """
      When the module is measured
      Then there is no circle of types

  Rule: Each type name in a function belongs to the module, to the platform or to something else

    The platform is the standard library, Foundation, Dispatch, and XCTest in a file that imports it. Its names come from
    a table that is part of the library.

    Scenario: A function that names one of each
      Given the Swift file:
        """swift
        import Foundation
        import SwiftUI
        struct Item {}
        func show(_ item: Item, on date: Date) -> Color { Color.red }
        """
      When the module is measured
      Then "show(_:on:)" names the types:
        | name  | named in  | belongs to |
        | Item  | signature | module     |
        | Date  | signature | platform   |
        | Color | signature | external   |
        | Color | body      | external   |

    Scenario: A type of the module's own comes before the platform's type of the same name
      Given the Swift file:
        """swift
        import Foundation
        struct Date {}
        func show(on date: Date) {}
        """
      When the module is measured
      Then "show(on:)" names the types:
        | name | named in  | belongs to |
        | Date | signature | module     |

  Rule: A name leads to the type that the compiler would take

    Scenario: A nested type comes before the module's type of the same name
      Given the Swift file:
        """swift
        struct Item {}
        struct Box { struct Item {} }
        struct Shop {
            var inner: Box.Item
        }
        """
      When the module is measured
      Then the types use each other as follows:
        | from | to       | which is | named in       |
        | Shop | Box.Item | concrete | storedProperty |

    # Inside a type that is a Sequence, `Element` is what the sequence holds. Today it is taken for the module's own
    # `Element`, which makes an edge that isn't there.
    # https://github.com/Joseph-Cursio/SwiftCodeMetrics/issues/14
    @wip
    Scenario: What a sequence holds isn't the module's type of that name
      Given the Swift file:
        """swift
        struct Element {}
        struct Item {}
        struct Bag: Sequence {
            func makeIterator() -> IndexingIterator<[Item]> { [Item]().makeIterator() }
            func first() -> Element? { nil }
        }
        """
      When the module is measured
      Then the types use each other as follows:
        | from | to   | which is | named in        |
        | Bag  | Item | concrete | body, signature |

    # In an extension of `Facts.Record`, the compiler doesn't look for names inside `Facts`. The library does, so it
    # takes `Record` for the type itself, and finds no edge.
    # https://github.com/Joseph-Cursio/SwiftCodeMetrics/issues/37
    @wip
    Scenario: In an extension of a nested type, a name isn't looked up in the type around it
      Given the Swift file:
        """swift
        struct Record { var name = "" }
        enum Facts { struct Record { var text = "" } }
        extension Facts.Record {
            init(_ record: Record) { text = record.name }
        }
        """
      When the module is measured
      Then the types use each other as follows:
        | from         | to     | which is | named in  |
        | Facts.Record | Record | concrete | signature |

    # Today the edge leads to `Odd`, because in an expression a name after a dot is taken for a type only if it starts with
    # a capital. As a property's type, `Odd.even` is found.
    # https://github.com/Joseph-Cursio/SwiftCodeMetrics/issues/39
    @wip
    Scenario: In an expression, a nested type with a small first letter is found
      Given the Swift file:
        """swift
        enum Odd {
            struct even { static let one = 1 }
        }
        struct User {
            func run() -> Int { Odd.even.one }
        }
        """
      When the module is measured
      Then the types use each other as follows:
        | from | to       | which is | named in |
        | User | Odd.even | concrete | body     |

    # Today the edge leads to `Shop.Shelf`. As a property's type, `Shop.Shelf<Int>.Item` is found, and so is
    # `Shelf<Int>.Item()` if `Shelf` isn't nested.
    # https://github.com/Joseph-Cursio/SwiftCodeMetrics/issues/41
    @wip
    Scenario: In an expression, a type in a generic type that is itself nested is found
      Given the Swift file:
        """swift
        enum Shop {
            enum Shelf<Kind> { struct Item {} }
        }
        struct User {
            func run() { _ = Shop.Shelf<Int>.Item() }
        }
        """
      When the module is measured
      Then the types use each other as follows:
        | from | to              | which is | named in |
        | User | Shop.Shelf.Item | concrete | body     |

  Rule: A type counts wherever it can be named

    # Today there is no edge: the library takes a name for a type when a dot, a call or `<` follows it, and not when a
    # square bracket does.
    # https://github.com/Joseph-Cursio/SwiftCodeMetrics/issues/38
    @wip
    Scenario: A type that is only read through its static subscript is used
      Given the Swift file:
        """swift
        enum Depot {
            static subscript(place: Int) -> Int { place }
        }
        struct User {
            func run() -> Int { Depot[1] }
        }
        """
      When the module is measured
      Then the types use each other as follows:
        | from | to    | which is  | named in |
        | User | Depot | namespace | body     |

    # Today there is no edge, though there is one for `associatedtype Held: Marked`.
    # https://github.com/Joseph-Cursio/SwiftCodeMetrics/issues/40
    @wip
    Scenario: The type that an associated type has by default is used
      Given the Swift file:
        """swift
        struct Item {}
        protocol Shelf {
            associatedtype Held = Item
        }
        """
      When the module is measured
      Then the types use each other as follows:
        | from  | to   | which is | named in   |
        | Shelf | Item | concrete | constraint |

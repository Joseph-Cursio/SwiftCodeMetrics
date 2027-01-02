Feature: Whether a type is really two types

  Some types hold two things that have nothing to do with each other, and would be simpler as two. To find them, the
  library puts two members in one group if they use the same stored property, or if one uses the other. The number of
  groups is called LCOM4. At 1 the type holds together, and at 2 or more it could be split, along the groups that are
  listed.

  Some types have no such number, and no_number.feature shows why.

  Rule: Members are in one group if they share a stored property, or if one uses the other

    Scenario: A class that looks after both the sign-in and the searches has two groups
      Given the Swift file:
        """swift
        final class Session {
            private var token: String?
            private var searches: [String] = []

            func signIn(_ new: String) { token = new }
            func signOut() { token = nil }
            func record(_ search: String) { searches.append(search) }
            func clear() { searches.removeAll() }
        }
        """
      When the module is measured
      Then the types are:
        | type    | groups |
        | Session | 2      |
      And the groups in "Session" are:
        | members                                | stored properties |
        | func signIn(_: String), func signOut() | token             |
        | func record(_: String), func clear()   | searches          |

    Scenario: One call between the two halves makes them one group
      Given the Swift file:
        """swift
        final class Session {
            private var token: String?
            private var searches: [String] = []

            func signIn(_ new: String) { token = new }
            func signOut() { token = nil; clear() }
            func record(_ search: String) { searches.append(search) }
            func clear() { searches.removeAll() }
        }
        """
      When the module is measured
      Then the types are:
        | type    | groups |
        | Session | 1      |

    Scenario: An extension in another file adds its members to the type's groups
      Given the Swift file "Session.swift":
        """swift
        struct Session {
            var token: String?
            var searches: [String] = []
            func isSignedIn() -> Bool { token != nil }
        }
        """
      And the Swift file "Session+Searches.swift":
        """swift
        extension Session {
            func last() -> String? { searches.last }
        }
        """
      When the module is measured
      Then the groups in "Session" are:
        | members                    | stored properties |
        | func isSignedIn() -> Bool  | token             |
        | func last() -> String?     | searches          |

  Rule: Members that would join or split a type for no good reason are left out, and listed

    # An init fills in every property, and a description prints every one, so each would join all the groups. A member that
    # uses no stored property would be a group by itself.
    Scenario: An init, a description, a static member and a member that uses nothing
      Given the Swift file:
        """swift
        struct Session {
            var token: String
            var searches: [String]
            init() { token = ""; searches = [] }
            static func make() -> Session { Session() }
            var description: String { token + searches.joined() }
            func help() -> String { "Sign in first." }
            func isSignedIn() -> Bool { token != "" }
            func last() -> String? { searches.last }
        }
        """
      When the module is measured
      Then the types are:
        | type    | groups |
        | Session | 2      |
      And the members of "Session" in no group are:
        | member                     | why                     |
        | func help() -> String      | uses no stored property |
        | init()                     | initializer             |
        | static func make() -> Session | typeLevel            |
        | var description: String    | descriptionWitness      |

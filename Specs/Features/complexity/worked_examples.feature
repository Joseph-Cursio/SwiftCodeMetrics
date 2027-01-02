Feature: What a function scores, in eighteen worked examples

  Cognitive complexity says how hard a function is to follow: 0 for code that reads straight through, and more for
  branches, for loops, and above all for one inside another. The rules are SonarSource's, with rules added for what
  only Swift has. Decisions are the places where the function can go two ways. SwiftLint is the number that SwiftLint's
  `cyclomatic_complexity` gives.

  These are the examples in section 6 of the specification, Docs/Spec.md, which gives the reasons. A test compares the
  code and the numbers here with the ones there. What each construct costs by itself is in construct_table.feature.

  Rule: A switch costs one point, and values that may be missing cost none

    Scenario: A flat switch costs one point, however many cases it has (example 6.2)
      Given the Swift file:
        """swift
        func label(for status: Subscription.Status) -> String {
            switch status {
            case .active, .trial:
                return "Active"
            case .suspended(let reason) where reason == .payment:
                return "Payment due"
            case .suspended:
                return "Suspended"
            case .cancelled, .expired:
                return "Ended"
            }
        }
        """
      When the file is measured
      Then the functions are:
        | function    | cognitive | decisions | SwiftLint |
        | label(for:) | 1         | 4         | 4         |
      And the cognitive points of "label(for:)" are:
        | line | what            | points |
        | 2    | switchStatement | 1      |

    Scenario: Optional chaining costs nothing (example 6.5)
      Given the Swift file:
        """swift
        func cityLabel(for order: Order?) -> String {
            let city = order?.customer?.address?.city?.capitalized
            order?.delegate?.didRequestLabel(for: order)
            return city ?? "Unknown"
        }
        """
      When the file is measured
      Then the functions are:
        | function        | cognitive | decisions | SwiftLint |
        | cityLabel(for:) | 0         | 1         | 0         |

    Scenario: A chain of ?? costs no points, but each ?? is a decision (example 6.6)
      Given the Swift file:
        """swift
        func timeout(override: Int?, environment: [String: String], config: Config?) -> Int {
            override
                ?? environment["TIMEOUT"].flatMap(Int.init)
                ?? config?.timeout
                ?? 30
        }
        """
      When the file is measured
      Then the functions are:
        | function                              | cognitive | decisions | SwiftLint |
        | timeout(override:environment:config:) | 0         | 3         | 0         |

  Rule: Each level of nesting makes what is inside cost more

    Scenario: A loop inside a loop costs more than the outer one, and the jump out of both costs one point (example 6.3)
      Given the Swift file:
        """swift
        func firstMatch(in grid: [[Int]], equalTo target: Int) -> (row: Int, col: Int)? {
            var found: (row: Int, col: Int)?
            outer: for (row, values) in grid.enumerated() {
                for (col, value) in values.enumerated() {
                    if value == target {
                        found = (row, col)
                        break outer
                    }
                }
            }
            return found
        }
        """
      When the file is measured
      Then the functions are:
        | function                | cognitive | decisions | SwiftLint |
        | firstMatch(in:equalTo:) | 7         | 3         | 3         |
      And the cognitive points of "firstMatch(in:equalTo:)" are:
        | line | what        | points |
        | 3    | loop        | 1      |
        | 4    | loop        | 2      |
        | 5    | ifStatement | 3      |
        | 7    | labeledJump | 1      |

    Scenario: Closures cost nothing, but what is inside them costs more (example 6.8)
      Given the Swift file:
        """swift
        func verifiedEmails(in teams: [Team]) -> [String] {
            teams
                .filter { $0.isActive }
                .flatMap { team in
                    team.members.compactMap { member in
                        guard member.isVerified else { return nil }
                        return member.email.isEmpty ? nil : member.email
                    }
                }
                .sorted { $0.lowercased() < $1.lowercased() }
        }
        """
      When the file is measured
      Then the functions are:
        | function            | cognitive | decisions | SwiftLint |
        | verifiedEmails(in:) | 4         | 2         | 1         |
      And the cognitive points of "verifiedEmails(in:)" are:
        | line | what           | points |
        | 6    | guardStatement | 1      |
        | 7    | ternary        | 3      |

    Scenario: In a SwiftUI body, an if costs more for every container around it (example 6.9)
      Given the Swift file:
        """swift
        var body: some View {
            List {
                if items.isEmpty {
                    ContentUnavailableView("No items", systemImage: "tray")
                } else {
                    ForEach(items) { item in
                        HStack {
                            Text(item.title)
                            if item.isFlagged {
                                Image(systemName: "flag.fill")
                            }
                        }
                    }
                }
            }
            .toolbar {
                if canAdd {
                    ToolbarItem { AddButton() }
                }
            }
        }
        """
      When the file is measured
      Then the functions are:
        | function | cognitive | decisions | SwiftLint |
        | body.get | 10        | 3         | 3         |
      And the cognitive points of "body.get" are:
        | line | what        | points |
        | 3    | ifStatement | 2      |
        | 5    | elseClause  | 1      |
        | 9    | ifStatement | 5      |
        | 17   | ifStatement | 2      |

    Scenario: `async let` and `Task` cost nothing, but an if inside a `Task` is nested (example 6.12)
      Given the Swift file:
        """swift
        func refresh() async {
            async let profile = api.fetchProfile()
            async let feed = api.fetchFeed()
            do {
                let (newProfile, newFeed) = try await (profile, feed)
                self.profile = newProfile
                self.feed = newFeed.filter { !$0.isHidden }
            } catch {
                Task { @MainActor in
                    if self.isVisible {
                        self.showError(error)
                    }
                }
            }
        }
        """
      When the file is measured
      Then the functions are:
        | function  | cognitive | decisions | SwiftLint |
        | refresh() | 4         | 2         | 2         |
      And the cognitive points of "refresh()" are:
        | line | what        | points |
        | 8    | catchClause | 1      |
        | 10   | ifStatement | 3      |

  Rule: A guard leaves early, so it costs one point wherever it is

    Scenario: Three guards, each with two conditions, cost two points each (example 6.1)
      Given the Swift file:
        """swift
        func validate(_ form: SignUpForm) throws -> Account {
            guard let name = form.name, !name.isEmpty else {
                throw ValidationError.missingName
            }
            guard let email = form.email, email.contains("@") else {
                throw ValidationError.invalidEmail
            }
            guard form.age >= 18 || form.hasGuardianConsent else {
                throw ValidationError.underage
            }
            return Account(name: name, email: email)
        }
        """
      When the file is measured
      Then the functions are:
        | function     | cognitive | decisions | SwiftLint |
        | validate(_:) | 6         | 6         | 3         |
      And the cognitive points of "validate(_:)" are:
        | line | what            | points |
        | 2    | guardStatement  | 1      |
        | 2    | conditionList   | 1      |
        | 5    | guardStatement  | 1      |
        | 5    | conditionList   | 1      |
        | 8    | guardStatement  | 1      |
        | 8    | logicalSequence | 1      |

    Scenario: A guard in a loop costs no more for being there, but code in its else does (example 6.17)
      Given the Swift file:
        """swift
        func firstValidToken(in lines: [String], strict: Bool) -> Token? {
            for line in lines {
                guard !line.isEmpty else { continue }
                guard let token = Token(line) else {
                    if strict {
                        log("bad token: \(line)")
                    }
                    continue
                }
                guard token.isSigned || !strict else { continue }
                return token
            }
            return nil
        }
        """
      When the file is measured
      Then the functions are:
        | function                    | cognitive | decisions | SwiftLint |
        | firstValidToken(in:strict:) | 8         | 6         | 5         |
      And the cognitive points of "firstValidToken(in:strict:)" are:
        | line | what            | points |
        | 2    | loop            | 1      |
        | 3    | guardStatement  | 1      |
        | 4    | guardStatement  | 1      |
        | 5    | ifStatement     | 3      |
        | 10   | guardStatement  | 1      |
        | 10   | logicalSequence | 1      |

  Rule: A list of conditions costs one point more, and && and || one for each run of the same operator

    Scenario: An if-let chain costs a point for each branch, and one for its list of conditions (example 6.4)
      Given the Swift file:
        """swift
        func displayName(for user: User?) -> String {
            if let user, let nickname = user.nickname, !nickname.isEmpty {
                return nickname
            } else if let user {
                return user.fullName
            } else {
                return "Guest"
            }
        }
        """
      When the file is measured
      Then the functions are:
        | function          | cognitive | decisions | SwiftLint |
        | displayName(for:) | 4         | 4         | 2         |
      And the cognitive points of "displayName(for:)" are:
        | line | what          | points |
        | 2    | ifStatement   | 1      |
        | 2    | conditionList | 1      |
        | 4    | elseIf        | 1      |
        | 6    | elseClause    | 1      |

    Scenario: Each run of && or of || costs a point, and so does the group after a ! (example 6.7)
      Given the Swift file:
        """swift
        func canEdit(_ user: User, _ document: Document) -> Bool {
            if user.isBanned { return false }
            return user.isAdmin
                || document.ownerID == user.id && !document.isLocked
                || document.isShared && !(user.isGuest || document.isArchived)
        }
        """
      When the file is measured
      Then the functions are:
        | function      | cognitive | decisions | SwiftLint |
        | canEdit(_:_:) | 6         | 6         | 1         |
      And the cognitive points of "canEdit(_:_:)" are:
        | line | what            | points |
        | 2    | ifStatement     | 1      |
        | 4    | logicalSequence | 1      |
        | 4    | logicalSequence | 1      |
        | 5    | logicalSequence | 1      |
        | 5    | logicalSequence | 1      |
        | 5    | logicalSequence | 1      |

    Scenario: The order of the conditions in a list makes no difference (example 6.18)
      Given the Swift file:
        """swift
        func shouldSyncA(_ item: Item, now: Date) -> Bool {
            if item.isDirty, item.isOnline || item.forceSync, let last = item.lastSync, now > last {
                return true
            }
            return false
        }

        func shouldSyncB(_ item: Item, now: Date) -> Bool {
            if item.isDirty, let last = item.lastSync, now > last, item.isOnline || item.forceSync {
                return true
            }
            return false
        }
        """
      When the file is measured
      Then the functions are:
        | function            | cognitive | decisions | SwiftLint |
        | shouldSyncA(_:now:) | 3         | 5         | 1         |
        | shouldSyncB(_:now:) | 3         | 5         | 1         |
      And the cognitive points of "shouldSyncA(_:now:)" are:
        | line | what            | points |
        | 2    | ifStatement     | 1      |
        | 2    | conditionList   | 1      |
        | 2    | logicalSequence | 1      |
      And the cognitive points of "shouldSyncB(_:now:)" are:
        | line | what            | points |
        | 9    | ifStatement     | 1      |
        | 9    | conditionList   | 1      |
        | 9    | logicalSequence | 1      |

  Rule: A jump to somewhere else costs a point

    Scenario: A function that calls itself costs one point for it, however often it does (example 6.10)
      Given the Swift file:
        """swift
        func depth(of node: TreeNode?) -> Int {
            guard let node else { return 0 }
            return 1 + max(depth(of: node.left), depth(of: node.right))
        }
        """
      When the file is measured
      Then the functions are:
        | function   | cognitive | decisions | SwiftLint |
        | depth(of:) | 2         | 1         | 1         |
      And the cognitive points of "depth(of:)" are:
        | line | what           | points |
        | 2    | guardStatement | 1      |
        | 3    | recursion      | 1      |

    Scenario: A fallthrough after other code costs a point, and one on its own doesn't (example 6.15)
      Given the Swift file:
        """swift
        func priority(of statusCode: Int) -> Int {
            var score = 0
            switch statusCode {
            case 500...:
                score += 10
                fallthrough
            case 400..<500:
                score += 5
            case 0:
                fallthrough
            case 1:
                score = 1
            default:
                break
            }
            return score
        }
        """
      When the file is measured
      Then the functions are:
        | function      | cognitive | decisions | SwiftLint |
        | priority(of:) | 2         | 3         | 3         |
      And the cognitive points of "priority(of:)" are:
        | line | what            | points |
        | 3    | switchStatement | 1      |
        | 6    | fallthroughJump | 1      |

  Rule: Handling errors and choosing a value cost what other branches do

    Scenario: Each catch costs a point, and its where and its second pattern cost none (example 6.11)
      Given the Swift file:
        """swift
        func loadConfig(from url: URL, attempt: Int = 0) -> Config {
            do {
                let data = try Data(contentsOf: url)
                return try JSONDecoder().decode(Config.self, from: data)
            } catch let error as DecodingError where error.isRecoverable {
                return .fallback
            } catch is DecodingError, is CocoaError {
                return .default
            } catch {
                if attempt < 3 {
                    return loadConfig(from: url, attempt: attempt + 1)
                }
                return .default
            }
        }
        """
      When the file is measured
      Then the functions are:
        | function                  | cognitive | decisions | SwiftLint |
        | loadConfig(from:attempt:) | 6         | 5         | 4         |
      And the cognitive points of "loadConfig(from:attempt:)" are:
        | line | what        | points |
        | 5    | catchClause | 1      |
        | 7    | catchClause | 1      |
        | 9    | catchClause | 1      |
        | 10   | ifStatement | 2      |
        | 11   | recursion   | 1      |

    Scenario: An if or a switch that gives a value costs what the statement does (example 6.13)
      Given the Swift file:
        """swift
        func shippingCost(for order: Order) -> Decimal {
            let base: Decimal = switch order.region {
            case .domestic: 5
            case .europe: 12
            case .worldwide: 20
            }
            let express: Decimal = if order.isExpress { 10 } else { 0 }
            return order.total > 100 ? 0 : base + express
        }
        """
      When the file is measured
      Then the functions are:
        | function           | cognitive | decisions | SwiftLint |
        | shippingCost(for:) | 4         | 4         | 4         |
      And the cognitive points of "shippingCost(for:)" are:
        | line | what            | points |
        | 2    | switchStatement | 1      |
        | 7    | ifStatement     | 1      |
        | 7    | elseClause      | 1      |
        | 8    | ternary         | 1      |

  Rule: Every half of an #if is there to be read, though only one is built

    Scenario: Both halves of an #if cost points, but only the larger one's decisions count (example 6.14)
      Given the Swift file:
        """swift
        func defaultLevel(verbose: Bool) -> LogLevel {
            #if DEBUG
            if verbose { return .trace }
            return .debug
            #else
            if verbose { return .info }
            return .warning
            #endif
        }
        """
      When the file is measured
      Then the functions are:
        | function               | cognitive | decisions | SwiftLint |
        | defaultLevel(verbose:) | 6         | 1         | 2         |
      And the cognitive points of "defaultLevel(verbose:)" are:
        | line | what                       | points |
        | 2    | conditionalCompilation     | 1      |
        | 3    | ifStatement                | 2      |
        | 5    | conditionalCompilationElse | 1      |
        | 6    | ifStatement                | 2      |

  Rule: Each function has a score of its own

    Scenario: A nested function has a score of its own, and adds nothing to the function around it (example 6.16)
      Given the Swift file:
        """swift
        func render(_ rows: [Row]) -> String {
            func cell(_ value: Int?) -> String {
                guard let value else { return "-" }
                return value < 0 ? "(\(-value))" : "\(value)"
            }
            return rows
                .map { row in row.values.map(cell).joined(separator: " | ") }
                .joined(separator: "\n")
        }
        """
      When the file is measured
      Then the functions are:
        | function   | cognitive | decisions | SwiftLint |
        | render(_:) | 0         | 0         | 0         |
        | cell(_:)   | 2         | 2         | 1         |
      And the cognitive points of "cell(_:)" are:
        | line | what           | points |
        | 3    | guardStatement | 1      |
        | 4    | ternary        | 1      |

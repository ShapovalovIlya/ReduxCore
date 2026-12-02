//
//  ReducerTest.swift
//  ReduxCore
//
//  Created by Илья Шаповалов on 06.07.2025.
//

import Testing
import ReducerDomain

struct CounterDomain: ReducerDomain {
    struct State: Equatable {
        var counter: Int = 0
    }
    
    enum Action: Equatable {
        case increment
        case decrement
    }
    
    var body: some ReducerOf<Self> {
        Reducer { state, action in
            switch action {
            case .increment:
                state.counter += 1
                
            case .decrement:
                state.counter -= 1
            }
        }
    }
}

struct ParentDomain: ReducerDomain {
    struct State {
        var child = CounterDomain.State()
        var saved: Int?
    }
    
    enum Action: Equatable, Sendable {
        case clearSaved
        case child(CounterDomain.Action)
        
        static var child: Prism<Self, CounterDomain.Action> {
            Prism(
                extract: { action in
                    guard case let .child(childAction) = action else {
                        return nil
                    }
                    return childAction
                },
            )
        }
    }
    
    var body: some ReducerOf<Self> {
        ChildReducer(
            state: \.child,
            prism: Action.child,
            reducer: CounterDomain.init
        )
        Reducer { state, action in
            switch action {
            case .clearSaved:
                state.saved = nil
                
            case .child(.increment), .child(.decrement):
                state.saved = state.child.counter
                
            case .child:
                break
            }
        }
    }
}

struct ReducerTest {
    let sut = CounterDomain()
    
    @Test func emptyReducerDoesNothing() async throws {
        var state = CounterDomain.State()
        let sut: some ReducerOf<CounterDomain> = EmptyReducer()
        
        sut.reduce(&state, action: .increment)
        
        #expect(state.counter == 0)
    }

    @Test func reducerMutatesState() async throws {
        var state = CounterDomain.State()
        
        sut.reduce(&state, action: .increment)
        #expect(state.counter == 1)
        
        sut.reduce(&state, action: .increment)
        #expect(state.counter == 2)
        
        sut.reduce(&state, action: .decrement)
        #expect(state.counter == 1)
    }

    @Test func parentSavesChildCalculations() async throws {
        var state = ParentDomain.State()
        let sut = ParentDomain()
        
        sut.reduce(&state, action: .child(.increment))
        #expect(state.child.counter == 1)
        #expect(state.saved == 1)
        
        sut.reduce(&state, action: .clearSaved)
        #expect(state.saved == nil)
    }
    
    @Test func parendSaveChildCalculations_1() async throws {
        var state = ParentDomain.State()
        let sut = ParentDomain()
        
        sut.reduce(&state, action: .child(.increment))
        #expect(state.child.counter == 1)
        #expect(state.saved == 1)
        
        sut.reduce(&state, action: .clearSaved)
        #expect(state.saved == nil)
    }
}

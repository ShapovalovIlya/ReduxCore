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
    }
    
    var body: some ReducerOf<Self> {
        ChildReducer(
            state: \.child,
            extract: { action in
                guard case let .child(childAction) = action else {
                    return nil
                }
                return childAction
            },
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

struct StagedDomain: ReducerDomain {
    struct State: Equatable {
        var log: [String] = []
    }
    
    enum Action: Equatable {
        case run
    }
    
    var body: some ReducerOf<Self> {
        Reducer { state, _ in
            state.log.append("a")
        }
        Reducer { state, _ in
            state.log.append("b")
        }
        Reducer { state, _ in
            state.log.append("c")
        }
    }
}

struct ReducerTest {

    @Test func emptyReducerDoesNothing() {
        var state = CounterDomain.State()
        let sut: some ReducerOf<CounterDomain> = EmptyReducer()
        
        sut.reduce(&state, action: .increment)
        
        #expect(state.counter == 0)
    }

    @Test func reducerMutatesState() {
        let sut = CounterDomain()
        var state = CounterDomain.State()
        
        sut.reduce(&state, action: .increment)
        #expect(state.counter == 1)
        
        sut.reduce(&state, action: .increment)
        #expect(state.counter == 2)
        
        sut.reduce(&state, action: .decrement)
        #expect(state.counter == 1)
    }

    @Test func parentSavesChildCalculations() {
        var state = ParentDomain.State()
        let sut = ParentDomain()
        
        sut.reduce(&state, action: .child(.increment))
        #expect(state.child.counter == 1)
        #expect(state.saved == 1)
        
        sut.reduce(&state, action: .clearSaved)
        #expect(state.saved == nil)
    }
    
    @Test func childNilExtractLeavesChildUntouchedAndCompositionContinues() {
        var state = ParentDomain.State()
        let sut = ParentDomain()
        
        sut.reduce(&state, action: .child(.increment))
        #expect(state.child.counter == 1)
        #expect(state.saved == 1)
        
        sut.reduce(&state, action: .clearSaved)
        #expect(state.child.counter == 1)
        #expect(state.saved == nil)
    }
    
    @Test func multiStageChainAppliesInDeclarationOrder() {
        var state = StagedDomain.State()
        let sut = StagedDomain()
        
        sut.reduce(&state, action: .run)
        #expect(state.log == ["a", "b", "c"])
    }
    
    @Test func reducerTypeErasureWrapsDomain() {
        let erased: some ReducerOf<CounterDomain> = Reducer(CounterDomain())
        var state = CounterDomain.State()
        
        erased.reduce(&state, action: .increment)
        erased.reduce(&state, action: .increment)
        erased.reduce(&state, action: .decrement)
        #expect(state.counter == 1)
    }

    @Test func combineCompositionRunsStagesInArgumentOrder() {
        var state = StagedDomain.State()
        let first = Reducer<StagedDomain.State, StagedDomain.Action> { state, _ in state.log = ["x"] }
        let second = Reducer<StagedDomain.State, StagedDomain.Action> { state, _ in state.log.append("y") }

        let combined = ReducerCombine.buildPartialBlock(accumulated: first, next: second)
        combined.reduce(&state, action: .run)

        #expect(state.log == ["x", "y"])
    }

    @Test func combineFirstIsEmptyIdentity() {
        let wrapped = ReducerCombine.buildPartialBlock(first: CounterDomain())
        var state = CounterDomain.State()

        wrapped.reduce(&state, action: .increment)

        #expect(state.counter == 1)
    }

    @Test func combineExpressionWrapsReducer() {
        let wrapped = ReducerCombine.buildExpression(CounterDomain())
        var state = CounterDomain.State()

        wrapped.reduce(&state, action: .increment)

        #expect(state.counter == 1)
    }
}

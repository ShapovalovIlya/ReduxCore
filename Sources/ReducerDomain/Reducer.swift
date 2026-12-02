//
//  Reducer.swift
//  ReduxCore
//
//  Created by Илья Шаповалов on 06.07.2025.
//

import Foundation

public struct Reducer<State, Action>: ReducerDomain {
    
    @usableFromInline
    let reducer: (inout State, Action) -> Void
    
    @inlinable
    public init(_ reduce: @escaping (inout State, Action) -> Void) {
        self.reducer = reduce
    }
    
    @inlinable
    public init(_ reducer: some ReducerDomain<State, Action>) {
        self.init(reducer.reduce)
    }
    
    @inlinable
    public func reduce(_ state: inout State, action: Action) {
        reducer(&state, action)
    }
}

public struct ChildReducer<State, Action, Child: ReducerDomain>: ReducerDomain {
    @usableFromInline
    let statePath: WritableKeyPath<State, Child.State>
    
    @usableFromInline
    let extract: @Sendable (Action) -> Child.Action?
    
    @usableFromInline
    let reducer: Child
    
    @inlinable
    public init(
        state: WritableKeyPath<State, Child.State>,
        extract: @escaping @Sendable (Action) -> Child.Action?,
        @ReducerCombine<Child.State, Child.Action> reducer: () -> Child
    ) {
        self.statePath = state
        self.extract = extract
        self.reducer = reducer()
    }
    
    @inlinable
    public func reduce(_ state: inout State, action: Action) {
        guard let childAction = extract(action) else { return }
        reducer.reduce(&state[keyPath: statePath], action: childAction)
    }
}

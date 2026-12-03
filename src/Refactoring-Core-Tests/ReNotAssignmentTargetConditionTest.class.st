Class {
	#name : 'ReNotAssignmentTargetConditionTest',
	#superclass : 'RBAbstractConditionTest',
	#category : 'Refactoring-Core-Tests-Conditions',
	#package : 'Refactoring-Core-Tests',
	#tag : 'Conditions'
}

{ #category : 'utilities' }
ReNotAssignmentTargetConditionTest >> assignmentNode [

	^ (OCParser parseMethod: 'm
		uuidData := ByteArray new: 16.
		^ uuidData') body statements first
]

{ #category : 'tests' }
ReNotAssignmentTargetConditionTest >> testAssignmentTargetExpectFalse [

	| precondition |
	precondition := ReNotAssignmentTargetCondition new subtree: self assignmentNode variable.

	self deny: precondition check
]

{ #category : 'tests' }
ReNotAssignmentTargetConditionTest >> testAssignmentValueExpectTrue [

	| precondition |
	precondition := ReNotAssignmentTargetCondition new subtree: self assignmentNode value.

	self assert: precondition check
]

{ #category : 'tests' }
ReNotAssignmentTargetConditionTest >> testNilSubtreeExpectFalse [

	| precondition |
	precondition := ReNotAssignmentTargetCondition new subtree: nil.

	self deny: precondition check
]

{ #category : 'tests' }
ReNotAssignmentTargetConditionTest >> testVariableReadExpectTrue [

	| precondition |
	precondition := ReNotAssignmentTargetCondition new subtree: (OCParser parseMethod: 'm
		uuidData := ByteArray new: 16.
		^ uuidData') body statements last value.

	self assert: precondition check
]

{ #category : 'tests' }
ReNotAssignmentTargetConditionTest >> testWholeAssignmentExpectTrue [

	| precondition |
	precondition := ReNotAssignmentTargetCondition new subtree: self assignmentNode.

	self assert: precondition check
]

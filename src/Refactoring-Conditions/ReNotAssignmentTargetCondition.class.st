"
I check that a subtree is not the variable on the left side of an assignment.

Extracting the target of an assignment (`x` in `x := 3`) into a method would produce `self foo := 3`, which is not valid code.
"
Class {
	#name : 'ReNotAssignmentTargetCondition',
	#superclass : 'ReSubtreeCondition',
	#category : 'Refactoring-Conditions',
	#package : 'Refactoring-Conditions'
}

{ #category : 'checking' }
ReNotAssignmentTargetCondition >> check [

	| parent |
	subtree ifNil: [ ^ false ].
	parent := subtree parent.
	parent ifNil: [ ^ true ].
	^ (parent isAssignment and: [ parent variable == subtree ]) not
]

{ #category : 'displaying' }
ReNotAssignmentTargetCondition >> violationMessageOn: aStream [

	aStream nextPutAll: 'Cannot extract the left hand side of an assignment.'
]

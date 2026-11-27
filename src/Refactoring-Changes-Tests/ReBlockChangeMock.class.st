"
I am a configurable mock change whose #executeNotifying: delegates to a block, used to test ReChangeManager and composite rollback behavior.
"
Class {
	#name : 'ReBlockChangeMock',
	#superclass : 'ReChange',
	#instVars : [
		'executeBlock'
	],
	#category : 'Refactoring-Changes-Tests',
	#package : 'Refactoring-Changes-Tests'
}

{ #category : 'instance creation' }
ReBlockChangeMock class >> onExecute: aBlock [

	^ self new
		executeBlock: aBlock;
		yourself
]

{ #category : 'accessing' }
ReBlockChangeMock >> executeBlock [

	^ executeBlock
]

{ #category : 'accessing' }
ReBlockChangeMock >> executeBlock: aBlock [

	executeBlock := aBlock
]

{ #category : 'private' }
ReBlockChangeMock >> executeNotifying: aBlock [

	^ executeBlock
		ifNil: [ self ]
		ifNotNil: [ executeBlock cull: self ]
]

{ #category : 'testing' }
ReBlockChangeMock >> isInScope: anEnvironment [

	^ true
]

{ #category : 'accessing' }
ReBlockChangeMock >> renameChangesForClass: oldClassName to: newClassName [

	^ self
]

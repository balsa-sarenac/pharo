"
I am a condition that checks that an extracted block does not assign variables defined outside of it.

The extracted method gets its own copy of those variables, so the assignments made when the block runs would never reach the method the block came from.
"
Class {
	#name : 'ReExtractedBlockDoesNotAssignOuterVariablesCondition',
	#superclass : 'ReSubtreeCondition',
	#instVars : [
		'variables'
	],
	#category : 'Refactoring-Conditions',
	#package : 'Refactoring-Conditions'
}

{ #category : 'checking' }
ReExtractedBlockDoesNotAssignOuterVariablesCondition >> check [

	subtree isBlock ifFalse: [ ^ true ].
	^ variables isEmptyOrNil
]

{ #category : 'accessing' }
ReExtractedBlockDoesNotAssignOuterVariablesCondition >> variables: aCollection [

	variables := aCollection
]

{ #category : 'displaying' }
ReExtractedBlockDoesNotAssignOuterVariablesCondition >> violationMessageOn: aStream [

	aStream
		nextPutAll: 'Cannot extract the block because it assigns ';
		nextPutAll: (', ' join: variables);
		nextPutAll: ', which the extracted method would only have a copy of.'
]

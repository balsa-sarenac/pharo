"
I am a condition that checks that the variables an extracted block reads are not assigned after the block is created.

The extracted method receives the values of those variables when it is called, so a block that the method answers keeps seeing those values even if the variables change later.

I cannot know when the block is evaluated, so I am conservative: an assignment counts when it does not end before the block starts, when it sits in a block that is not inlined, or when it sits in an inlined loop whose message also contains the extracted block.
"
Class {
	#name : 'ReExtractedBlockCapturedVariablesNotReassignedCondition',
	#superclass : 'ReSubtreeCondition',
	#instVars : [
		'variables',
		'violators'
	],
	#category : 'Refactoring-Conditions',
	#package : 'Refactoring-Conditions'
}

{ #category : 'checking' }
ReExtractedBlockCapturedVariablesNotReassignedCondition >> check [

	subtree isBlock ifFalse: [ ^ true ].
	violators := (variables ifNil: [ #(  ) ]) select: [ :each | self isReassigned: each ].
	^ violators isEmpty
]

{ #category : 'private' }
ReExtractedBlockCapturedVariablesNotReassignedCondition >> isReassigned: aName [

	| definingNode |
	definingNode := subtree whichUpNodeDefines: aName.
	^ subtree methodNode allChildren anySatisfy: [ :each |
		  each isAssignment and: [
			  each variable name = aName and: [
				  (each whichUpNodeDefines: aName) == definingNode and: [
					  each stop >= subtree start or: [ self mayRunAgain: each before: definingNode ] ] ] ] ]
]

{ #category : 'private' }
ReExtractedBlockCapturedVariablesNotReassignedCondition >> mayRunAgain: anAssignment before: aDefiningNode [

	| node |
	node := anAssignment parent.
	[ node isNil or: [ node == aDefiningNode ] ] whileFalse: [
		(node isBlock and: [
			 node isInlined not or: [
				 node isInlinedLoop and: [ subtree start between: node parent start and: node parent stop ] ] ]) ifTrue: [ ^ true ].
		node := node parent ].
	^ false
]

{ #category : 'accessing' }
ReExtractedBlockCapturedVariablesNotReassignedCondition >> variables: aCollection [

	variables := aCollection
]

{ #category : 'displaying' }
ReExtractedBlockCapturedVariablesNotReassignedCondition >> violationMessageOn: aStream [

	| names |
	names := violators ifNil: [ #(  ) ].
	names size = 1 ifTrue: [
		^ aStream
			  nextPutAll: 'The extracted block would keep the value the variable ';
			  nextPutAll: names first;
			  nextPutAll: ' has when the new method is called, but it is assigned again after the block is created.' ].
	aStream
		nextPutAll: 'The extracted block would keep the values the variables ';
		nextPutAll: (', ' join: names);
		nextPutAll: ' have when the new method is called, but they are assigned again after the block is created.'
]

// SPDX-License-Identifier: GPL-2.0
import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import QtQuick.Window
import QtQuick.Dialogs
import org.kde.kirigami as Kirigami
import org.subsurfacedivelog.mobile 1.0

Kirigami.ScrollablePage {
	id: page
	objectName: "DiveList"
	title: qsTr("Dive list")
	verticalScrollBarPolicy: Qt.ScrollBarAlwaysOff

	// Hamburger menu button
	globalToolBarStyle: Kirigami.ApplicationHeaderStyle.ToolBar

	// Left action to open global drawer (hamburger menu)
	Kirigami.ColumnView.preventStealing: true
	property int dlHorizontalPadding: Kirigami.Units.gridUnit / 2 - Kirigami.Units.smallSpacing  + 1
	// AI-generated (Claude): spacing of the dive cards
	property int cardMargin: Kirigami.Units.largeSpacing * 2
	property int cardSpacing: Kirigami.Units.smallSpacing
	property QtObject diveListModel: null
	readonly property bool filterFieldFocused: sitefilter.activeFocus
	// we want to use our own colors for Kirigami, so let's define our colorset
	Kirigami.Theme.inherit: false
	Kirigami.Theme.colorSet: Kirigami.Theme.Button
	Kirigami.Theme.backgroundColor: subsurfaceTheme.backgroundColor
	Kirigami.Theme.textColor: subsurfaceTheme.textColor

	supportsRefreshing: true
	onRefreshingChanged: {
		if (refreshing) {
			if (Backend.cloud_verification_status === Enums.CS_VERIFIED) {
				detailsWindow.endEditMode()
				// AI-generated (Claude): Do not replace a refusal notification with a success message.
				if (manager.saveChangesCloud(true))
					showPassiveNotification(qsTr("Completed manual sync with cloud\n") + manager.syncState)
				refreshing = false
			} else {
				manager.appendTextToLog("sync with cloud storage requested, but credentialStatus is " + Backend.cloud_verification_status)
				manager.appendTextToLog("no syncing, turn off spinner")
				refreshing = false
			}
		}
	}

	Component {
		id: diveOrTripDelegate
		Kirigami.SwipeListItem {
			// this allows us to access properties of the currentItem from outside
			property var modelData: model
			property var view: ListView.view
			property bool selected: !isTrip && current // don't use 'checked' for this as that confuses QML as it tries
			property bool invalid: isInvalid === true
			id: diveOrTripDelegateItem
			padding: 0
			supportsMouseEvents: true
			anchors {
				left: parent ? parent.left : undefined
				right: parent ? parent.right : undefined
			}
			height: delegateInnerItem.height
			// AI-generated (Claude): the card shows the pressed / selected state itself
			backgroundColor: subsurfaceTheme.backgroundColor
			activeBackgroundColor: subsurfaceTheme.backgroundColor

			onSelectedChanged: {
				if (selected && index !== view.currentIndex)
					view.currentIndex = index;
			}

			// When clicked, a trip expands / unexpands, a dive is opened in DiveDetails
			onClicked: {
				view.currentIndex = index
				if (isTrip) {
					manager.appendTextToLog("clicked on trip " + tripTitle)
					// toggle expand (backend to deal with unexpand other trip)
					diveModel.toggle(model.row);
				} else {
					manager.appendTextToLog("clicked on dive")
					if (detailsWindow.state === "view") {
						manager.selectRow(model.row);
						showPage(detailsWindow)
					}
				}
			}
			// use this to select a dive without switching to dive details; instead open context drawer
			onPressAndHold: {
				view.currentIndex = index
				manager.appendTextToLog("press and hold on trip or dive; open context drawer")
				manager.selectRow(model.row)
				contextDrawer.open()
			}

			// AI-generated (Claude)
			// Redesigned rows: a trip is a plain section header (location, date and
			// number of dives), a dive is a rounded card with location and date on
			// the left and depth / duration on the right.
			Item {
				id: delegateInnerItem
				width: page.width
				height: isTrip ? tripHeader.height : diveCard.height + 2 * cardSpacing

				Item {
					id: tripHeader
					visible: isTrip
					height: visible ? tripTitleLabel.height + tripInfoLabel.height + Kirigami.Units.largeSpacing * 2 + Kirigami.Units.smallSpacing : 0
					anchors {
						left: parent.left
						right: parent.right
						leftMargin: cardMargin + Kirigami.Units.smallSpacing
						rightMargin: cardMargin + Kirigami.Units.smallSpacing
					}
					Controls.Label {
						id: tripTitleLabel
						text: visible ? ((undefined !== tripLocation && "" !== tripLocation) ? tripLocation : qsTr("Unnamed trip")) : ""
						visible: isTrip
						elide: Text.ElideRight
						maximumLineCount: 1
						font.weight: Font.DemiBold
						font.pointSize: subsurfaceTheme.regularPointSize * 1.1
						color: subsurfaceTheme.textColor
						anchors {
							left: parent.left
							right: tripChevron.left
							rightMargin: Kirigami.Units.smallSpacing
							bottom: tripInfoLabel.top
						}
					}
					// points down while the dives of the trip are listed, right otherwise
					Kirigami.Icon {
						id: tripChevron
						visible: isTrip
						source: ":/icons/expand_more.svg"
						color: subsurfaceTheme.secondaryTextColor
						width: Kirigami.Units.iconSizes.small
						height: width
						rotation: tripExpanded === true ? 0 : -90
						Behavior on rotation { NumberAnimation { duration: Kirigami.Units.shortDuration } }
						anchors {
							right: parent.right
							verticalCenter: parent.verticalCenter
							verticalCenterOffset: Kirigami.Units.smallSpacing / 2
						}
					}
					Controls.Label {
						id: tripInfoLabel
						// e.g. "Oct '14 - 6 dives (2 hidden)" while a filter hides some of them
						text: visible ? tripShortDate.replace("\n", " ") + "  ·  " + qsTr("%n dive(s)", "", tripNrDives) +
							     (tripShownDives < tripNrDives ? "  " + qsTr("(%1 hidden)").arg(tripNrDives - tripShownDives) : "") : ""
						visible: isTrip
						elide: Text.ElideRight
						font.pointSize: subsurfaceTheme.smallPointSize
						color: subsurfaceTheme.secondaryTextColor
						anchors {
							left: parent.left
							right: tripChevron.left
							bottom: parent.bottom
							bottomMargin: Kirigami.Units.smallSpacing
						}
					}
				}

				Kirigami.ShadowedRectangle {
					id: diveCard
					visible: !isTrip
					height: visible ? diveCardContent.height + 2 * Kirigami.Units.largeSpacing : 0
					anchors {
						left: parent.left
						right: parent.right
						verticalCenter: parent.verticalCenter
						leftMargin: cardMargin
						rightMargin: cardMargin
					}
					radius: Kirigami.Units.largeSpacing * 1.5
					color: selected ? subsurfaceTheme.lightPrimaryColor :
					       diveOrTripDelegateItem.pressed ? Qt.darker(subsurfaceTheme.cardColor, 1.04) : subsurfaceTheme.cardColor
					border.width: selected ? 2 : 0
					border.color: subsurfaceTheme.primaryColor
					shadow.size: Kirigami.Units.smallSpacing * 2
					shadow.yOffset: 1
					shadow.color: Qt.rgba(0, 0, 0, subsurfaceTheme.currentTheme === "Dark" ? 0.4 : 0.08)
					opacity: invalid ? 0.55 : 1.0

					Item {
						id: diveCardContent
						height: Math.max(locationText.height + dateLabel.height, depthLabel.height + durationLabel.height) + Kirigami.Units.smallSpacing
						anchors {
							left: parent.left
							right: parent.right
							verticalCenter: parent.verticalCenter
							leftMargin: Kirigami.Units.largeSpacing * 1.5
							rightMargin: Kirigami.Units.largeSpacing * 1.5
						}
						Controls.Label {
							id: locationText
							text: (undefined !== location && "" != location) ? location : qsTr("<unnamed dive site>")
							font.weight: Font.Medium
							font.strikeout: invalid
							font.pointSize: subsurfaceTheme.regularPointSize
							elide: Text.ElideRight
							maximumLineCount: 1 // needed for elide to work at all
							color: subsurfaceTheme.textColor
							anchors {
								left: parent.left
								right: depthLabel.left
								rightMargin: Kirigami.Units.largeSpacing
								top: parent.top
							}
						}
						Controls.Label {
							id: dateLabel
							text: "#" + number + "  ·  " + ((undefined !== dateTime) ? dateTime : "")
							elide: Text.ElideRight
							maximumLineCount: 1
							font.pointSize: subsurfaceTheme.smallPointSize
							font.strikeout: invalid
							color: subsurfaceTheme.secondaryTextColor
							anchors {
								left: parent.left
								right: durationLabel.left
								rightMargin: Kirigami.Units.largeSpacing
								top: locationText.bottom
								topMargin: Kirigami.Units.smallSpacing / 2
							}
						}
						Controls.Label {
							id: depthLabel
							text: (undefined !== depth) ? depth : ""
							font.weight: Font.DemiBold
							font.pointSize: subsurfaceTheme.regularPointSize
							font.strikeout: invalid
							color: subsurfaceTheme.primaryColor
							horizontalAlignment: Text.AlignRight
							anchors {
								right: parent.right
								top: parent.top
							}
						}
						Controls.Label {
							id: durationLabel
							text: (undefined !== duration) ? duration : ""
							font.pointSize: subsurfaceTheme.smallPointSize
							font.strikeout: invalid
							color: subsurfaceTheme.secondaryTextColor
							horizontalAlignment: Text.AlignRight
							anchors {
								right: parent.right
								top: depthLabel.bottom
								topMargin: Kirigami.Units.smallSpacing / 2
							}
						}
					}
				}
			}
		}
	}

	property alias currentItem: diveListView.currentItem

	property QtObject removeDiveFromTripAction: Kirigami.Action {
		text: visible ? qsTr ("Remove dive %1 from trip").arg(currentItem.modelData.number) : ""
		icon { name: ":/icons/chevron_left.svg" }
		visible: currentItem && currentItem.modelData && !currentItem.modelData.isTrip && currentItem.modelData.diveInTrip === true
		onTriggered: {
			manager.removeDiveFromTrip(currentItem.modelData.id)
		}
	}
	property QtObject addDiveToTripAboveAction: Kirigami.Action {
		text: visible ? qsTr ("Add dive %1 to trip above").arg(currentItem.modelData.number) : ""
		icon { name: ":/icons/expand_less.svg" }
		visible: currentItem && currentItem.modelData && !currentItem.modelData.isTrip && currentItem.modelData.diveInTrip === false && currentItem.modelData.tripAbove !== -1
		onTriggered: {
			manager.addDiveToTrip(currentItem.modelData.id, currentItem.modelData.tripAbove)
		}
	}
	property QtObject addDiveToTripBelowAction: Kirigami.Action {
		text: visible ? qsTr ("Add dive %1 to trip below").arg(currentItem.modelData.number) : ""
		icon { name: ":/icons/expand_more.svg" }
		visible: currentItem && currentItem.modelData && !currentItem.modelData.isTrip && currentItem.modelData.diveInTrip === false && currentItem.modelData.tripBelow !== -1
		onTriggered: {
			manager.addDiveToTrip(currentItem.modelData.id, currentItem.modelData.tripBelow)
		}
	}
	property QtObject createTripForDiveAction: Kirigami.Action {
		text: visible ? qsTr("Create trip with dive %1").arg(currentItem.modelData.number) : ""
		icon { name: ":/icons/list-add" }
		visible: currentItem && currentItem.modelData && !currentItem.modelData.isTrip && currentItem.modelData.diveInTrip === false
		onTriggered: {
			manager.addTripForDive(currentItem.modelData.id)
		}
	}

	property QtObject mergeWithDiveAboveAction: Kirigami.Action {
		text: visible ? qsTr ("Merge dive %1 with dive above").arg(currentItem.modelData.number) : ""
		icon { name: ":/icons/expand_less.svg" }
		visible: currentItem && currentItem.modelData && !currentItem.modelData.isTrip && currentItem.modelData.diveAbove !== -1 && manager.canMerge(currentItem.modelData.id, currentItem.modelData.diveAbove)
		onTriggered: {
			manager.mergeDives(currentItem.modelData.id, currentItem.modelData.diveAbove)
		}
	}
	property QtObject mergeWithDiveBelowAction: Kirigami.Action {
		text: visible ? qsTr ("Merge dive %1 with dive below").arg(currentItem.modelData.number) : ""
		icon { name: ":/icons/expand_more.svg" }
		visible: currentItem && currentItem.modelData && !currentItem.modelData.isTrip && currentItem.modelData.diveBelow !== -1 && manager.canMerge(currentItem.modelData.id, currentItem.modelData.diveBelow)
		onTriggered: {
			manager.mergeDives(currentItem.modelData.id, currentItem.modelData.diveBelow)
		}
	}

	property QtObject toggleInvalidAction: Kirigami.Action {
		text: currentItem && currentItem.modelData && currentItem.modelData.isInvalid ? qsTr("Mark dive as valid") : qsTr("Mark dive as invalid")
		// icon: { name: "TBD" }
		visible: currentItem && currentItem.modelData && !currentItem.modelData.isTrip
		onTriggered: manager.toggleDiveInvalid(currentItem.modelData.id)
	}
	property QtObject deleteAction: Kirigami.Action {
		text: qsTr("Delete dive")
		icon { name: ":/icons/trash-empty.svg" }
		visible: currentItem && currentItem.modelData && !currentItem.modelData.isTrip
		onTriggered: manager.deleteDive(currentItem.modelData.id)
	}
	property QtObject mapAction: Kirigami.Action {
		text: qsTr("Show on map")
		icon { name: ":/icons/gps" }
		visible: currentItem && currentItem.modelData && !currentItem.modelData.isTrip && currentItem.modelData.gps !== ""
		onTriggered: {
			showMap()
			mapPage.centerOnDiveSite(currentItem.modelData.diveSite)
		}
	}
	property QtObject tripDetailsEdit: Kirigami.Action {
		text: qsTr("Edit trip details")
		icon { name: ":/icons/trip_details.svg" }
		visible: currentItem && currentItem.modelData && currentItem.modelData.isTrip
		onTriggered: {
			tripEditWindow.tripId = currentItem.modelData.tripId
			tripEditWindow.tripLocation = currentItem.modelData.tripLocation
			tripEditWindow.tripNotes = currentItem.modelData.tripNotes
			showPage(tripEditWindow)
		}
	}

	property QtObject undoAction: Kirigami.Action {
		text: qsTr("Undo") + " " + manager.undoText
		icon { name: ":/icons/undo.svg" }
		enabled: manager.undoText !== ""
		onTriggered: manager.undo()
	}
	property QtObject redoAction: Kirigami.Action {
		text: qsTr("Redo") + " " + manager.redoText
		icon { name: ":/icons/redo.svg" }
		enabled: manager.redoText !== ""
		onTriggered: manager.redo()
	}
	property var contextactions: [ removeDiveFromTripAction, createTripForDiveAction, addDiveToTripAboveAction, addDiveToTripBelowAction, mergeWithDiveAboveAction, mergeWithDiveBelowAction, toggleInvalidAction, deleteAction, mapAction, tripDetailsEdit, undoAction, redoAction ]
	property var contextualActions: (Backend.cloud_verification_status === Enums.CS_VERIFIED ||
	                                  Backend.cloud_verification_status === Enums.CS_NOCLOUD)
	                                 ? contextactions : []

	function setupActions() {
		page.actions = []
		if (Backend.cloud_verification_status === Enums.CS_VERIFIED || Backend.cloud_verification_status === Enums.CS_NOCLOUD) {
			page.title = qsTr("Dive list")
			if (diveListView.count === 0)
				showPassiveNotification(qsTr("Please tap the '+' button to add a dive (or download dives from a supported dive computer)"), 3000)
		} else {
			page.title = qsTr("Cloud credentials")
		}
	}

	function toggleFilter() {
		rootItem.filterToggle = !rootItem.filterToggle
		if (!rootItem.filterToggle) {
			sitefilter.focus = false
			Qt.inputMethod.hide()
			if (sitefilter.text)
				sitefilter.text = "" // onTextChanged clears the manager filter
			else
				manager.setFilter("", 0)
		}
		// On opening, filterBar.onEnabledChanged focuses the field after the
		// header animation. Showing the keyboard here is too early.
	}

	Connections {
		target: pageStack
		function onDepthChanged() {
			// Statistics removes the list from the stack but still uses the
			// shared dive filter. Clear before Statistics is pushed, but not
			// while another page is merely stacked above the list.
			if (pageStack.depth === 0 && rootItem.filterToggle)
				toggleFilter()
		}
		function onCurrentItemChanged() {
			if (pageStack.currentItem === page && rootItem.filterToggle) {
				Qt.callLater(function() {
					if (pageStack.currentItem === page && filterBar.enabled) {
						sitefilter.forceActiveFocus()
						Qt.inputMethod.show()
					}
				})
			}
		}
	}

	Controls.Label {
		property bool showProcessingText: manager.diveListProcessing
		anchors.fill: parent
		horizontalAlignment: Text.AlignHCenter
		verticalAlignment: Text.AlignVCenter
		text: diveListModel && !showProcessingText ? qsTr("No dives in dive list") : qsTr("Please wait, updating the dive list")
		visible: diveListView.visible && diveListView.count === 0
		onShowProcessingTextChanged: {
			manager.appendTextToLog("============diveListProcessing is " + showProcessingText)
		}
	}

	// Keep the ScrollView below the animated header; the Page's contentItem
	// geometry otherwise stays at the top and the first dive draws beneath it.
	Binding { target: page.contentItem; property: "anchors.top"; value: filterHeader.bottom }

	header: Rectangle {
		id: filterHeader
		visible: height > 0
		implicitHeight: filterBar.implicitHeight + 2 * Kirigami.Units.smallSpacing
		height: 0
		clip: true
		color: subsurfaceTheme.backgroundColor
		enabled: rootItem.filterToggle
		states: [
			State {
				name: "isVisible"
				when: rootItem.filterToggle
				PropertyChanges { target: filterHeader; height: filterHeader.implicitHeight }
			},
			State {
				name: "isHidden"
				when: !rootItem.filterToggle
				PropertyChanges { target: filterHeader; height: 0 }
			}
		]
		transitions: [
			Transition { NumberAnimation { property: "height"; duration: 400; easing.type: Easing.InOutQuad }}
		]
		RowLayout {
			id: filterBar
			anchors.left: parent.left
			anchors.right: parent.right
			anchors.verticalCenter: parent.verticalCenter
			anchors.leftMargin: Kirigami.Units.gridUnit / 2
			anchors.rightMargin: Kirigami.Units.gridUnit / 2
			// Do not show partially clipped controls while the header is resizing.
			opacity: filterHeader.height >= filterHeader.implicitHeight - 1 ? 1 : 0
			enabled: filterHeader.enabled && opacity > 0
			TemplateSlimComboBox {
				id: sitefilterMode
				model: ListModel {
					ListElement {text: qsTr("Fulltext")}
					ListElement {text: qsTr("People")}
					ListElement {text: qsTr("Tags")}
				}
				font.pointSize: subsurfaceTheme.smallPointSize
				Layout.minimumWidth: 0
				Layout.preferredWidth: Math.min(Kirigami.Units.gridUnit * 8, filterBar.width * 0.3)
				Layout.maximumWidth: filterBar.width * 0.3
				onActivated: {
					manager.setFilter(sitefilter.text, currentIndex)
					// The popup takes focus while selecting a mode. Restore it only
					// after the popup has closed.
					Qt.callLater(function() {
						if (rootItem.filterToggle && page.visible && filterBar.enabled) {
							sitefilter.forceActiveFocus()
							Qt.inputMethod.show()
						}
					})
				}
			}
			SsrfTextField  {
				id: sitefilter
				verticalAlignment: TextInput.AlignVCenter
				Layout.fillWidth: true
				text: ""
				placeholderText: sitefilterMode.currentText
				placeholderTextColor: subsurfaceTheme.secondaryTextColor
				onTextChanged: {
					manager.setFilter(text, sitefilterMode.currentIndex)
				}
			}
			TemplateLabel {
				id: numShown
				verticalAlignment: Text.AlignVCenter
				text: diveModel.shown
			}
			onEnabledChanged: {
				if (enabled && page.visible) {
					sitefilter.forceActiveFocus()
					Qt.inputMethod.show()
				}
			}
		}
	}

	Item {
		parent: page
		z: 999
		anchors.bottom: parent.bottom
		anchors.left: parent.left
		anchors.right: parent.right
		height: Kirigami.Units.gridUnit * 3 + Kirigami.Units.smallSpacing * 2
		visible: Backend.cloud_verification_status === Enums.CS_VERIFIED || Backend.cloud_verification_status === Enums.CS_NOCLOUD
		Row {
			anchors.centerIn: parent
			spacing: Kirigami.Units.gridUnit
			SsrfToolButton {
				iconSource: "qrc:/icons/ic_filter_list.svg"
				onClicked: {
					toggleFilter()
				}
			}
			SsrfToolButton {
				iconSource: "qrc:/icons/downloadDC.svg"
				highlighted: true
				onClicked: rootItem.showDownloadPage()
			}
			SsrfToolButton {
				iconSource: "qrc:/icons/list-add.svg"
				onClicked: startAddDive()
			}
		}
	}

	ListView {
		id: diveListView
		anchors.fill: parent
		model: diveListModel
		currentIndex: -1
		delegate: diveOrTripDelegate
		boundsBehavior: Flickable.DragOverBounds
		maximumFlickVelocity: parent.height * 5
		bottomMargin: Kirigami.Units.gridUnit * 4
		cacheBuffer: 0
		Component.onCompleted: {
			manager.appendTextToLog("finished setting up the diveListView")
		}
		onVisibleChanged: {
			if (visible)
				setupActions()
		}
	}

	property QtObject downloadFromDCAction: Kirigami.Action {
		icon {
			name: ":/icons/downloadDC"
			color: subsurfaceTheme.primaryColor
		}
		text: qsTr("Download dives")
		onTriggered: {
			rootItem.showDownloadPage()
		}
	}

	property QtObject addDiveAction: Kirigami.Action {
		icon {
			name: ":/icons/list-add"
			color: subsurfaceTheme.textColor
		}
		text: qsTr("Add dive")
		onTriggered: {
			startAddDive()
		}
	}

	property QtObject filterToggleAction: Kirigami.Action {
		icon {
			name: ":icons/ic_filter_list"
			color: subsurfaceTheme.textColor
		}
		text: qsTr("Filter dives")
		onTriggered: {
			toggleFilter()
		}
	}

	onBackRequested: function(event) {
		if (startPage.visible && diveListView.count > 0 &&
		    Backend.cloud_verification_status !== Enums.CS_INCORRECT_USER_PASSWD) {
			Backend.cloud_verification_status = oldStatus
			event.accepted = true;
		}
		if (!startPage.visible) {
			if (globalDrawer.visible) {
				globalDrawer.close()
				event.accepted = true
			}
			if (contextDrawer.visible) {
				contextDrawer.close()
				event.accepted = true
			}
			if (event.accepted === false && Qt.platform.os !== "ios") {
				manager.quit()
			}
			// let's make sure Kirigami doesn't quit on our behalf
			event.accepted = true
		}
	}

	function setCurrentDiveListIndex(idx, noScroll) {
		// pick the dive in the dive list and make sure its trip is expanded
		diveListView.currentIndex = idx
		if (diveListModel)
			diveListModel.setActiveTrip(diveListView.currentItem.modelData.tripId)

		// updating the index of the ListView triggers a non-linear scroll
		// animation that can be very slow. the fix is to stop this animation
		// by setting contentY to itself and then using positionViewAtIndex().
		// the downside is that the view jumps to the index immediately.
		if (noScroll) {
			diveListView.contentY = diveListView.contentY
			diveListView.positionViewAtIndex(idx, ListView.Center)
		}
	}
}

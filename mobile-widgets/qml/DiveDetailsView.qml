// SPDX-License-Identifier: GPL-2.0
import QtQuick
import QtQuick.Dialogs
import QtQuick.Layouts
import QtQuick.Controls as Controls
import org.subsurfacedivelog.mobile 1.0
import org.kde.kirigami as Kirigami

Item {
	id: detailsView
	property int myId: -1
	property bool panningProfile: false
	// Keep rating and visibility stars distinct from the surrounding text. The
	// bright yellow-orange remains legible on the dark background, while the
	// darker orange provides sufficient contrast on the light themes.
	// AI-generated (Claude): every theme except "Dark" has a light background
	property color activeStarColor: subsurfaceTheme.currentTheme !== "Dark" ? "#a65f00" : "#ffcc00"
	property color inactiveStarColor: subsurfaceTheme.currentTheme !== "Dark" ? "#616161" : "#b0b0b0"

	function resetZoom() {
		qmlProfile.scale = 1.0
		qmlProfile.lastScale = 1.0
		qmlProfile.xOffset = 0
		qmlProfile.yOffset = 0
		qmlProfile.opacity = 1.0
		profileMouseArea.dragging = false
		panningProfile = false
	}

	width: diveDetailsPage.width - diveDetailsPage.leftPadding - diveDetailsPage.rightPadding
	height: divePlate.implicitHeight + bottomLayout.implicitHeight + Kirigami.Units.largeSpacing * 3 + Kirigami.Units.iconSizes.large

	Connections {
		target: rootItem
		function onSettingsChanged() {
			qmlProfile.update()
		}
	}

	Rectangle {
		z: 99
		color: subsurfaceTheme.textColor
		opacity: 0.3
		width: Kirigami.Units.smallSpacing/4
		anchors {
			right: parent.right
			top: parent.top
			bottom: parent.bottom
		}
	}
	// AI-generated (Claude)
	// Redesigned dive details: a header with the key figures of the dive, the
	// profile in a card, and the remaining information in a card of label /
	// value rows, followed by tags and notes. Empty fields are not shown.

	// Note: inline components do not see the ids of this file, so everything
	// they need is passed in as a property.
	component StatTile: ColumnLayout {
		property string caption
		property string value
		// split a formatted value like "28m", "1:01h" or "30.2°C" into number and unit
		readonly property var parts: /^([-+]?[\d.,:]+)\s*(.*)$/.exec(value)
		spacing: 0
		Layout.fillWidth: true
		Layout.preferredWidth: 1 // equal widths
		Controls.Label {
			text: caption.toUpperCase()
			font.pointSize: subsurfaceTheme.smallPointSize * 0.8
			font.letterSpacing: 0.5
			color: subsurfaceTheme.secondaryTextColor
			elide: Text.ElideRight
			Layout.fillWidth: true
		}
		RowLayout {
			spacing: Kirigami.Units.smallSpacing / 2
			Controls.Label {
				text: value === "" ? "\u2013" : parts ? parts[1] : value
				font.pointSize: subsurfaceTheme.titlePointSize
				font.weight: Font.DemiBold
				color: subsurfaceTheme.textColor
				Layout.alignment: Qt.AlignBaseline
			}
			Controls.Label {
				text: value !== "" && parts ? parts[2] : ""
				font.pointSize: subsurfaceTheme.smallPointSize
				color: subsurfaceTheme.secondaryTextColor
				Layout.alignment: Qt.AlignBaseline
			}
		}
	}

	component StarRow: Row {
		property string caption
		property int stars
		property color activeColor
		property color inactiveColor
		spacing: Kirigami.Units.smallSpacing / 2
		Controls.Label {
			id: starCaption
			text: caption
			font.pointSize: subsurfaceTheme.smallPointSize
			color: subsurfaceTheme.secondaryTextColor
			rightPadding: Kirigami.Units.smallSpacing
		}
		Repeater {
			model: 5
			Kirigami.Icon {
				required property int index
				width: subsurfaceTheme.regularPointSize * 1.2
				height: width
				anchors.verticalCenter: starCaption.verticalCenter
				source: stars > index ? ":/icons/ic_star.svg" : ":/icons/ic_star_border.svg"
				isMask: true
				color: stars > index ? activeColor : inactiveColor
			}
		}
	}

	component InfoRow: ColumnLayout {
		property string label
		property string value
		property bool separator: true
		visible: value !== ""
		spacing: 0
		Layout.fillWidth: true
		Rectangle {
			visible: separator
			Layout.fillWidth: true
			Layout.preferredHeight: 1
			color: subsurfaceTheme.textColor
			opacity: 0.08
		}
		RowLayout {
			Layout.fillWidth: true
			Layout.topMargin: Kirigami.Units.largeSpacing
			Layout.bottomMargin: Kirigami.Units.largeSpacing
			Controls.Label {
				text: label
				font.pointSize: subsurfaceTheme.regularPointSize
				color: subsurfaceTheme.secondaryTextColor
				Layout.alignment: Qt.AlignTop
			}
			Controls.Label {
				text: value
				font.pointSize: subsurfaceTheme.regularPointSize
				color: subsurfaceTheme.textColor
				wrapMode: Text.WrapAtWordBoundaryOrAnywhere
				horizontalAlignment: Text.AlignRight
				Layout.fillWidth: true
				Layout.alignment: Qt.AlignTop
			}
		}
	}

	component Card: Kirigami.ShadowedRectangle {
		Layout.fillWidth: true
		color: subsurfaceTheme.cardColor
		radius: Kirigami.Units.largeSpacing * 1.5
		shadow.size: Kirigami.Units.smallSpacing * 2
		shadow.yOffset: 1
		shadow.color: Qt.rgba(0, 0, 0, subsurfaceTheme.currentTheme === "Dark" ? 0.4 : 0.08)
	}

	ColumnLayout {
		id: divePlate
		spacing: Kirigami.Units.smallSpacing
		anchors {
			left: parent.left
			right: parent.right
			top: parent.top
			leftMargin: Kirigami.Units.largeSpacing * 2
			rightMargin: Kirigami.Units.largeSpacing * 2
			topMargin: Kirigami.Units.largeSpacing
		}
		Controls.Label {
			id: locationText
			text: (undefined !== location && "" !== location) ? location : qsTr("<unnamed dive site>")
			font.weight: Font.Bold
			font.pointSize: subsurfaceTheme.titlePointSize
			wrapMode: Text.WrapAtWordBoundaryOrAnywhere
			color: subsurfaceTheme.textColor
			Layout.fillWidth: true
			MouseArea {
				anchors.fill: parent
				enabled: gpsDecimal !== ""
				onClicked: {
					showMap()
					mapPage.centerOnDiveSite(diveSite)
				}
			}
		}
		Controls.Label {
			text: "#" + number + "  \u00b7  " + dateTime +
			      (surfaceInterval !== "" ? "  \u00b7  " + qsTr("Surface interval:") + " " + surfaceInterval : "")
			font.pointSize: subsurfaceTheme.smallPointSize
			color: subsurfaceTheme.secondaryTextColor
			wrapMode: Text.WrapAtWordBoundaryOrAnywhere
			Layout.fillWidth: true
		}
		Card {
			Layout.topMargin: Kirigami.Units.largeSpacing
			Layout.preferredHeight: statsColumn.implicitHeight + 2 * Kirigami.Units.largeSpacing * 1.5
			ColumnLayout {
				id: statsColumn
				spacing: Kirigami.Units.largeSpacing
				anchors {
					fill: parent
					margins: Kirigami.Units.largeSpacing * 1.5
				}
				GridLayout {
					// four in a row when there is room, two by two otherwise
					columns: detailsView.width > Kirigami.Units.gridUnit * 22 ? 4 : 2
					rowSpacing: Kirigami.Units.largeSpacing
					columnSpacing: Kirigami.Units.largeSpacing
					Layout.fillWidth: true
					StatTile { caption: qsTr("Max. depth"); value: depth }
					StatTile { caption: qsTr("Duration"); value: duration }
					StatTile { caption: qsTr("Water temp."); value: waterTemp }
					StatTile { caption: qsTr("SAC"); value: sac }
				}
				Rectangle {
					Layout.fillWidth: true
					Layout.preferredHeight: 1
					color: subsurfaceTheme.textColor
					opacity: 0.08
				}
				Flow {
					Layout.fillWidth: true
					spacing: Kirigami.Units.gridUnit
					StarRow { caption: qsTr("Rating:"); stars: rating; activeColor: activeStarColor; inactiveColor: inactiveStarColor }
					StarRow { caption: qsTr("Visibility:"); stars: viz; activeColor: activeStarColor; inactiveColor: inactiveStarColor }
				}
			}
		}
	}
	GridLayout {
		id: bottomLayout
		anchors {
			top: divePlate.bottom
			left: parent.left
			right: parent.right
			leftMargin: Kirigami.Units.largeSpacing * 2
			rightMargin: Kirigami.Units.largeSpacing * 2
			topMargin: Kirigami.Units.largeSpacing * 2
		}
		columns: 3
		rowSpacing: Kirigami.Units.largeSpacing * 2
		columnSpacing: Kirigami.Units.smallSpacing

		Card {
			visible: !noDive
			Layout.columnSpan: 3
			// a 4:3 profile on a phone, flatter on wide panes (e.g. iPhone Duo unfolded)
			Layout.preferredHeight: width * (width > Kirigami.Units.gridUnit * 30 ? 0.55 : 0.75)
			Item {
				anchors {
					fill: parent
					margins: Kirigami.Units.largeSpacing
				}
				clip: true
				QMLProfile {
					id: qmlProfile
					visible: !noDive
					anchors.fill: parent
					clip: true
					property real lastScale: 1.0 // final scale at the end of previous pinch
					diveId: detailsView.myId
					PinchArea {
						anchors.fill: parent
						pinch.dragAxis: Pinch.XAndYAxis
						onPinchStarted: {
							// it's possible that we thought this was a pan and reduced opacity
							// before realizing that this is actually a pinch/zoom. So let's reset this
							// just in case
							qmlProfile.opacity = 1.0
							if (manager.verboseEnabled)
								manager.appendTextToLog("pinch started w/ previousScale " + qmlProfile.lastScale)
						}
						onPinchUpdated: {
							if (pinch.scale * qmlProfile.lastScale < 1.0)
								qmlProfile.lastScale = 1.0 / pinch.scale // this way we never shrink and the changes stay smooth
							// the underlying widget deals with the scaling, no need to send an update request
							qmlProfile.scale = pinch.scale * qmlProfile.lastScale
							if (manager.verboseEnabled)
								manager.appendTextToLog("pinch updated to scale " + qmlProfile.scale);
						}
						onPinchFinished: {
							// remember the final scale value so we can continue from there next time the user pinches
							qmlProfile.lastScale = pinch.scale * qmlProfile.lastScale
						}

						MouseArea {
							id: profileMouseArea
							// we want to pan the profile if we are zoomed in, but we want to immediately
							// pass the mouse events through to the ListView if we are not. That way you
							// can swipe through the dive list, even if you happen to swipe the profile
							property bool isZoomed: qmlProfile.scale - 1.0 > 0.02

							// this indicates that we are actually dragging
							property bool dragging: false
							// cursor/finger position as we start dragging
							property real initialX
							property real initialY
							// the offset previously used to show the profile
							property real oldXOffset
							property real oldYOffset

							// if the profile is not scaled in, don't start panning
							// but if the profile is scaled in, then start almost immediately
							pressAndHoldInterval: isZoomed ? 50 : 50000

							// pass events through to the parent and eventually into the ListView
							propagateComposedEvents: true

							// for testing / debugging on a desktop
							scrollGestureEnabled: true
							onWheel: function (wheel) {
								manager.appendTextToLog("wheel " + wheel.angleDelta)
								if (wheel.angleDelta.y > 0)
									qmlProfile.scale += 0.2
								if (wheel.angleDelta.y < 0 && qmlProfile.scale > 1.1)
									qmlProfile.scale -= 0.2
							}

							anchors.fill: parent
							onPressed: function(mouse) {
								if (!isZoomed)
									mouse.accepted = false
							}
							onPressAndHold: function(mouse) {
								dragging = true
								detailsView.panningProfile = true
								oldXOffset = qmlProfile.xOffset
								oldYOffset = qmlProfile.yOffset
								initialX = mouse.x
								initialY = mouse.y
								if (manager.verboseEnabled)
									manager.appendTextToLog("press and hold at mouse " + Math.round(10 * mouse.x) / 10 + " / " + Math.round(10 * mouse.y) / 10)
								// give visual feedback to the user that they now can drag
								qmlProfile.opacity = 0.5
							}
							onPositionChanged: function(mouse) {
								if (dragging) {
									// mouse coordinates are already in the scaled-down coordinate
									// space (MouseArea is a child of the scaled qmlProfile), so
									// no additional division by scale is needed
									var x = mouse.x - initialX
									var y = mouse.y - initialY
									if (manager.verboseEnabled)
										manager.appendTextToLog("drag mouse " + Math.round(10 * mouse.x) / 10 + " / " + Math.round(10 * mouse.y) / 10 + " delta " + Math.round(x) + " / " + Math.round(y))
									qmlProfile.xOffset = oldXOffset + x
									qmlProfile.yOffset = oldYOffset + y
									qmlProfile.update()
								} else {
									mouse.accepted = false
								}
							}
							onReleased: function(mouse) {
								if (dragging) {
									// reset things
									dragging = false
									detailsView.panningProfile = false
									qmlProfile.opacity = 1.0
								}
								mouse.accepted = false
							}
							onCanceled: {
								// touch was stolen (e.g. by PinchArea) - clean up panning state
								if (dragging) {
									dragging = false
									detailsView.panningProfile = false
									qmlProfile.opacity = 1.0
								}
							}
							onClicked: function(mouse) {
								// reset the position if not zoomed in
								if (!isZoomed) {
									qmlProfile.xOffset = qmlProfile.yOffset = oldXOffset = oldYOffset = 0
									mouse.accepted = false
								}
							}
						}
					}
				}
			}
		}
		TemplateLabelSmall {
			id: noProfile
			visible: noDive
			Layout.fillWidth: true
			Layout.columnSpan: 3
			Layout.margins: Kirigami.Units.gridUnit
			horizontalAlignment: Text.AlignHCenter
			text: qsTr("No profile to show")
		}
		// under the profile
		// -----------------
		RowLayout {
			visible: qmlProfile.numDC > 1
			Layout.columnSpan: 3
			Layout.fillWidth: true
			Layout.minimumWidth: 0
			Item {
				Layout.fillWidth: true
			}
			// AI-generated (Claude): round chevron buttons instead of text buttons
			SsrfToolButton {
				id: prevDC
				iconSource: "qrc:/icons/chevron_left.svg"
				onClicked: {
					qmlProfile.prevDC()
				}
			}
			Controls.Label {
				text: qsTr("Dive computer")
				font.pointSize: subsurfaceTheme.smallPointSize
				color: subsurfaceTheme.secondaryTextColor
				Layout.leftMargin: Kirigami.Units.largeSpacing
				Layout.rightMargin: Kirigami.Units.largeSpacing
			}
			SsrfToolButton {
				id: nextDC
				iconSource: "qrc:/icons/chevron_left.svg"
				rotation: 180
				onClicked: {
					qmlProfile.nextDC()
				}
			}
			Item {
				Layout.fillWidth: true
			}
		}

		Card {
			id: infoCard
			Layout.columnSpan: 3
			visible: suit !== "" || airTemp !== "" || cylinder !== "" || sumWeight !== "" || diveGuide !== "" || buddy !== ""
			Layout.preferredHeight: infoColumn.implicitHeight + 2 * Kirigami.Units.smallSpacing
			ColumnLayout {
				id: infoColumn
				spacing: 0
				anchors {
					left: parent.left
					right: parent.right
					top: parent.top
					leftMargin: Kirigami.Units.largeSpacing * 1.5
					rightMargin: Kirigami.Units.largeSpacing * 1.5
					topMargin: Kirigami.Units.smallSpacing
				}
				InfoRow { label: qsTr("Suit"); value: suit; separator: false }
				InfoRow { label: qsTr("Air temp."); value: airTemp; separator: suit !== "" }
				InfoRow { label: qsTr("Cylinder"); value: cylinder; separator: suit !== "" || airTemp !== "" }
				InfoRow { label: qsTr("Weight"); value: sumWeight; separator: suit !== "" || airTemp !== "" || cylinder !== "" }
				InfoRow { label: qsTr("Dive guide"); value: diveGuide; separator: suit !== "" || airTemp !== "" || cylinder !== "" || sumWeight !== "" }
				InfoRow { label: qsTr("Buddy"); value: buddy; separator: suit !== "" || airTemp !== "" || cylinder !== "" || sumWeight !== "" || diveGuide !== "" }
			}
		}

		// tags as chips
		Flow {
			visible: tags !== ""
			Layout.columnSpan: 3
			Layout.fillWidth: true
			spacing: Kirigami.Units.smallSpacing * 1.5
			Repeater {
				model: tags !== "" ? tags.split(",").map(function(t) { return t.trim() }).filter(function(t) { return t !== "" }) : []
				Rectangle {
					required property string modelData
					color: subsurfaceTheme.lightPrimaryColor
					radius: height / 2
					height: tagLabel.implicitHeight + Kirigami.Units.smallSpacing * 2
					width: tagLabel.implicitWidth + Kirigami.Units.largeSpacing * 2.5
					Controls.Label {
						id: tagLabel
						anchors.centerIn: parent
						text: modelData
						font.pointSize: subsurfaceTheme.smallPointSize
						color: subsurfaceTheme.lightPrimaryTextColor
					}
				}
			}
		}

		Card {
			visible: notes !== ""
			Layout.columnSpan: 3
			Layout.preferredHeight: notesColumn.implicitHeight + 2 * Kirigami.Units.largeSpacing * 1.5
			ColumnLayout {
				id: notesColumn
				spacing: Kirigami.Units.smallSpacing
				anchors {
					left: parent.left
					right: parent.right
					top: parent.top
					margins: Kirigami.Units.largeSpacing * 1.5
				}
				Controls.Label {
					text: qsTr("Notes")
					font.pointSize: subsurfaceTheme.smallPointSize
					font.weight: Font.DemiBold
					color: subsurfaceTheme.secondaryTextColor
				}
				Controls.Label {
					id: txtNotes
					text: notes
					focus: true
					Layout.fillWidth: true
					wrapMode: TextEdit.WrapAtWordBoundaryOrAnywhere
					color: subsurfaceTheme.textColor
					textFormat: Text.RichText
				}
			}
		}
		Item {
			Layout.columnSpan: 3
			Layout.fillWidth: true
			Layout.minimumHeight: Kirigami.Units.gridUnit * 6
		}
	}
}

// Written by tools/embed.py: the modules in Swift and the library of C that an app finds.
#include "c.h"
#include <string.h>

// One after the other with a line between them, as the compiler has them: it takes the pages of this file for its own. The last
// is said first: what is static is put down from the end.
#define IN_A_ROW __attribute__((section(".rodata.library"), aligned(1))) static const uint8_t

IN_A_ROW modules__UIKit_UserNotifications_Scenes_swift[] = {
#embed "../../ios/modules/_UIKit_UserNotifications/Scenes.swift" suffix(,)
10};
IN_A_ROW modules__Translation_SwiftUI_Asking_swift[] = {
#embed "../../ios/modules/_Translation_SwiftUI/Asking.swift" suffix(,)
10};
IN_A_ROW modules__SwiftData_SwiftUI_Query_swift[] = {
#embed "../../ios/modules/_SwiftData_SwiftUI/Query.swift" suffix(,)
10};
IN_A_ROW modules__SpriteKit_SwiftUI_SpriteView_swift[] = {
#embed "../../ios/modules/_SpriteKit_SwiftUI/SpriteView.swift" suffix(,)
10};
IN_A_ROW modules__SceneKit_SwiftUI_SceneView_swift[] = {
#embed "../../ios/modules/_SceneKit_SwiftUI/SceneView.swift" suffix(,)
10};
IN_A_ROW modules__RealityKit_SwiftUI_RealityView_swift[] = {
#embed "../../ios/modules/_RealityKit_SwiftUI/RealityView.swift" suffix(,)
10};
IN_A_ROW modules__PassKit_SwiftUI_Buttons_swift[] = {
#embed "../../ios/modules/_PassKit_SwiftUI/Buttons.swift" suffix(,)
10};
IN_A_ROW modules__ModelIO_SceneKit_Bridges_swift[] = {
#embed "../../ios/modules/_ModelIO_SceneKit/Bridges.swift" suffix(,)
10};
IN_A_ROW modules__Metal_SpriteKit_Renderer_swift[] = {
#embed "../../ios/modules/_Metal_SpriteKit/Renderer.swift" suffix(,)
10};
IN_A_ROW modules__Intents_UserNotifications_Messages_swift[] = {
#embed "../../ios/modules/_Intents_UserNotifications/Messages.swift" suffix(,)
10};
IN_A_ROW modules__GameController_UIKit_Opens_swift[] = {
#embed "../../ios/modules/_GameController_UIKit/Opens.swift" suffix(,)
10};
IN_A_ROW modules__EventKit_MapKit_Locations_swift[] = {
#embed "../../ios/modules/_EventKit_MapKit/Locations.swift" suffix(,)
10};
IN_A_ROW modules__CoreSpotlight_FoundationModels_Tool_swift[] = {
#embed "../../ios/modules/_CoreSpotlight_FoundationModels/Tool.swift" suffix(,)
10};
IN_A_ROW modules__CoreNFC_UIKit_Opens_swift[] = {
#embed "../../ios/modules/_CoreNFC_UIKit/Opens.swift" suffix(,)
10};
IN_A_ROW modules__CoreML_Vision_Models_swift[] = {
#embed "../../ios/modules/_CoreML_Vision/Models.swift" suffix(,)
10};
IN_A_ROW modules__CoreLocation_UserNotifications_Places_swift[] = {
#embed "../../ios/modules/_CoreLocation_UserNotifications/Places.swift" suffix(,)
10};
IN_A_ROW modules__CoreLocation_UIKit_Headings_swift[] = {
#embed "../../ios/modules/_CoreLocation_UIKit/Headings.swift" suffix(,)
10};
IN_A_ROW modules__CoreData_UIKit_ManagedDocument_swift[] = {
#embed "../../ios/modules/_CoreData_UIKit/ManagedDocument.swift" suffix(,)
10};
IN_A_ROW modules__CoreData_SwiftUI_Fetching_swift[] = {
#embed "../../ios/modules/_CoreData_SwiftUI/Fetching.swift" suffix(,)
10};
IN_A_ROW modules__CoreData_CoreSpotlight_Exporter_swift[] = {
#embed "../../ios/modules/_CoreData_CoreSpotlight/Exporter.swift" suffix(,)
10};
IN_A_ROW modules__CoreData_CloudKit_Shared_swift[] = {
#embed "../../ios/modules/_CoreData_CloudKit/Shared.swift" suffix(,)
10};
IN_A_ROW modules__Contacts_UIKit_Icon_swift[] = {
#embed "../../ios/modules/_Contacts_UIKit/Icon.swift" suffix(,)
10};
IN_A_ROW modules__Contacts_MapKit_Placemarks_swift[] = {
#embed "../../ios/modules/_Contacts_MapKit/Placemarks.swift" suffix(,)
10};
IN_A_ROW modules__Contacts_CoreLocation_Placemarks_swift[] = {
#embed "../../ios/modules/_Contacts_CoreLocation/Placemarks.swift" suffix(,)
10};
IN_A_ROW modules__CloudKit_UIKit_Sharing_swift[] = {
#embed "../../ios/modules/_CloudKit_UIKit/Sharing.swift" suffix(,)
10};
IN_A_ROW modules__Charts_Spatial_Angles_swift[] = {
#embed "../../ios/modules/_Charts_Spatial/Angles.swift" suffix(,)
10};
IN_A_ROW modules__AVFoundation_RealityKit_Films_swift[] = {
#embed "../../ios/modules/_AVFoundation_RealityKit/Films.swift" suffix(,)
10};
IN_A_ROW modules_XCUIAutomation_Location_swift[] = {
#embed "../../ios/modules/XCUIAutomation/Location.swift" suffix(,)
10};
IN_A_ROW modules_XCUIAutomation_Interruptions_swift[] = {
#embed "../../ios/modules/XCUIAutomation/Interruptions.swift" suffix(,)
10};
IN_A_ROW modules_XCUIAutomation_Home_swift[] = {
#embed "../../ios/modules/XCUIAutomation/Home.swift" suffix(,)
10};
IN_A_ROW modules_XCUIAutomation_Elements_swift[] = {
#embed "../../ios/modules/XCUIAutomation/Elements.swift" suffix(,)
10};
IN_A_ROW modules_XCUIAutomation_Audits_swift[] = {
#embed "../../ios/modules/XCUIAutomation/Audits.swift" suffix(,)
10};
IN_A_ROW modules_XCUIAutomation_Application_swift[] = {
#embed "../../ios/modules/XCUIAutomation/Application.swift" suffix(,)
10};
IN_A_ROW modules_XCTest_XCTest_swift[] = {
#embed "../../ios/modules/XCTest/XCTest.swift" suffix(,)
10};
IN_A_ROW modules_XCTest_Waiting_swift[] = {
#embed "../../ios/modules/XCTest/Waiting.swift" suffix(,)
10};
IN_A_ROW modules_XCTest_Suites_swift[] = {
#embed "../../ios/modules/XCTest/Suites.swift" suffix(,)
10};
IN_A_ROW modules_XCTest_Measuring_swift[] = {
#embed "../../ios/modules/XCTest/Measuring.swift" suffix(,)
10};
IN_A_ROW modules_XCTest_Issues_swift[] = {
#embed "../../ios/modules/XCTest/Issues.swift" suffix(,)
10};
IN_A_ROW modules_XCTest_Assertions_swift[] = {
#embed "../../ios/modules/XCTest/Assertions.swift" suffix(,)
10};
IN_A_ROW modules_WorkoutKit_WorkoutKit_swift[] = {
#embed "../../ios/modules/WorkoutKit/WorkoutKit.swift" suffix(,)
10};
IN_A_ROW modules_WidgetKit_Widgets_swift[] = {
#embed "../../ios/modules/WidgetKit/Widgets.swift" suffix(,)
10};
IN_A_ROW modules_WidgetKit_Views_swift[] = {
#embed "../../ios/modules/WidgetKit/Views.swift" suffix(,)
10};
IN_A_ROW modules_WebRTC_WebRTC_swift[] = {
#embed "../../ios/modules/WebRTC/WebRTC.swift" suffix(,)
10};
IN_A_ROW modules_WebKit_Wire_swift[] = {
#embed "../../ios/modules/WebKit/Wire.swift" suffix(,)
10};
IN_A_ROW modules_WebKit_WebView_swift[] = {
#embed "../../ios/modules/WebKit/WebView.swift" suffix(,)
10};
IN_A_ROW modules_WebKit_WebKit_swift[] = {
#embed "../../ios/modules/WebKit/WebKit.swift" suffix(,)
10};
IN_A_ROW modules_WebKit_Swiping_swift[] = {
#embed "../../ios/modules/WebKit/Swiping.swift" suffix(,)
10};
IN_A_ROW modules_WebKit_Stores_swift[] = {
#embed "../../ios/modules/WebKit/Stores.swift" suffix(,)
10};
IN_A_ROW modules_WebKit_Showing_swift[] = {
#embed "../../ios/modules/WebKit/Showing.swift" suffix(,)
10};
IN_A_ROW modules_WebKit_Rules_swift[] = {
#embed "../../ios/modules/WebKit/Rules.swift" suffix(,)
10};
IN_A_ROW modules_WebKit_Paper_swift[] = {
#embed "../../ios/modules/WebKit/Paper.swift" suffix(,)
10};
IN_A_ROW modules_WebKit_Pages_swift[] = {
#embed "../../ios/modules/WebKit/Pages.swift" suffix(,)
10};
IN_A_ROW modules_WebKit_Holding_swift[] = {
#embed "../../ios/modules/WebKit/Holding.swift" suffix(,)
10};
IN_A_ROW modules_WebKit_Heard_swift[] = {
#embed "../../ios/modules/WebKit/Heard.swift" suffix(,)
10};
IN_A_ROW modules_WebKit_Finding_swift[] = {
#embed "../../ios/modules/WebKit/Finding.swift" suffix(,)
10};
IN_A_ROW modules_WebKit_Films_swift[] = {
#embed "../../ios/modules/WebKit/Films.swift" suffix(,)
10};
IN_A_ROW modules_WebKit_Filling_swift[] = {
#embed "../../ios/modules/WebKit/Filling.swift" suffix(,)
10};
IN_A_ROW modules_WebKit_Downloads_swift[] = {
#embed "../../ios/modules/WebKit/Downloads.swift" suffix(,)
10};
IN_A_ROW modules_WebKit_Detecting_swift[] = {
#embed "../../ios/modules/WebKit/Detecting.swift" suffix(,)
10};
IN_A_ROW modules_WebKit_Choices_swift[] = {
#embed "../../ios/modules/WebKit/Choices.swift" suffix(,)
10};
IN_A_ROW modules_WebKit_Challenges_swift[] = {
#embed "../../ios/modules/WebKit/Challenges.swift" suffix(,)
10};
IN_A_ROW modules_WeatherKit_WeatherKit_swift[] = {
#embed "../../ios/modules/WeatherKit/WeatherKit.swift" suffix(,)
10};
IN_A_ROW modules_WatchConnectivity_WatchConnectivity_swift[] = {
#embed "../../ios/modules/WatchConnectivity/WatchConnectivity.swift" suffix(,)
10};
IN_A_ROW modules_VisionKit_VisionKit_swift[] = {
#embed "../../ios/modules/VisionKit/VisionKit.swift" suffix(,)
10};
IN_A_ROW modules_Vision_Vision_swift[] = {
#embed "../../ios/modules/Vision/Vision.swift" suffix(,)
10};
IN_A_ROW modules_Vision_Requests_swift[] = {
#embed "../../ios/modules/Vision/Requests.swift" suffix(,)
10};
IN_A_ROW modules_VideoToolbox_VideoToolbox_swift[] = {
#embed "../../ios/modules/VideoToolbox/VideoToolbox.swift" suffix(,)
10};
IN_A_ROW modules_VideoSubscriberAccount_VideoSubscriberAccount_swift[] = {
#embed "../../ios/modules/VideoSubscriberAccount/VideoSubscriberAccount.swift" suffix(,)
10};
IN_A_ROW modules_UserNotificationsUI_UserNotificationsUI_swift[] = {
#embed "../../ios/modules/UserNotificationsUI/UserNotificationsUI.swift" suffix(,)
10};
IN_A_ROW modules_UserNotifications_UserNotifications_swift[] = {
#embed "../../ios/modules/UserNotifications/UserNotifications.swift" suffix(,)
10};
IN_A_ROW modules_UniformTypeIdentifiers_UTType_swift[] = {
#embed "../../ios/modules/UniformTypeIdentifiers/UTType.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Zooming_swift[] = {
#embed "../../ios/modules/UIKit/Zooming.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_ZoomTurn_swift[] = {
#embed "../../ios/modules/UIKit/ZoomTurn.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_WritingTools_swift[] = {
#embed "../../ios/modules/UIKit/WritingTools.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Wheels_swift[] = {
#embed "../../ios/modules/UIKit/Wheels.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_VisualFormat_swift[] = {
#embed "../../ios/modules/UIKit/VisualFormat.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Viewports_swift[] = {
#embed "../../ios/modules/UIKit/Viewports.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_ViewMore_swift[] = {
#embed "../../ios/modules/UIKit/ViewMore.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_View_swift[] = {
#embed "../../ios/modules/UIKit/View.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Veils_swift[] = {
#embed "../../ios/modules/UIKit/Veils.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Vectors_swift[] = {
#embed "../../ios/modules/UIKit/Vectors.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Values_swift[] = {
#embed "../../ios/modules/UIKit/Values.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Updates_swift[] = {
#embed "../../ios/modules/UIKit/Updates.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_UpdateLink_swift[] = {
#embed "../../ios/modules/UIKit/UpdateLink.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Unavailable_swift[] = {
#embed "../../ios/modules/UIKit/Unavailable.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Turning_swift[] = {
#embed "../../ios/modules/UIKit/Turning.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Transitions_swift[] = {
#embed "../../ios/modules/UIKit/Transitions.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Traits_swift[] = {
#embed "../../ios/modules/UIKit/Traits.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Ties_swift[] = {
#embed "../../ios/modules/UIKit/Ties.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Things_swift[] = {
#embed "../../ios/modules/UIKit/Things.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_TextScope_swift[] = {
#embed "../../ios/modules/UIKit/TextScope.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_TextNames_swift[] = {
#embed "../../ios/modules/UIKit/TextNames.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_TextItems_swift[] = {
#embed "../../ios/modules/UIKit/TextItems.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_TextInteraction_swift[] = {
#embed "../../ios/modules/UIKit/TextInteraction.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_TextInput_swift[] = {
#embed "../../ios/modules/UIKit/TextInput.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_TextFormatting_swift[] = {
#embed "../../ios/modules/UIKit/TextFormatting.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_TextDrop_swift[] = {
#embed "../../ios/modules/UIKit/TextDrop.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_TextDrag_swift[] = {
#embed "../../ios/modules/UIKit/TextDrag.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_TextChecker_swift[] = {
#embed "../../ios/modules/UIKit/TextChecker.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Text_swift[] = {
#embed "../../ios/modules/UIKit/Text.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Tabs_swift[] = {
#embed "../../ios/modules/UIKit/Tabs.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Tables_swift[] = {
#embed "../../ios/modules/UIKit/Tables.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_TableTold_swift[] = {
#embed "../../ios/modules/UIKit/TableTold.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_TableFar_swift[] = {
#embed "../../ios/modules/UIKit/TableFar.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_TableChanges_swift[] = {
#embed "../../ios/modules/UIKit/TableChanges.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Table_swift[] = {
#embed "../../ios/modules/UIKit/Table.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_TabMore_swift[] = {
#embed "../../ios/modules/UIKit/TabMore.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_SystemMore_swift[] = {
#embed "../../ios/modules/UIKit/SystemMore.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_SystemAsks_swift[] = {
#embed "../../ios/modules/UIKit/SystemAsks.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Symbols_swift[] = {
#embed "../../ios/modules/UIKit/Symbols.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_SymbolWriting_swift[] = {
#embed "../../ios/modules/UIKit/SymbolWriting.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_SymbolWords_swift[] = {
#embed "../../ios/modules/UIKit/SymbolWords.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_SymbolTemplate_swift[] = {
#embed "../../ios/modules/UIKit/SymbolTemplate.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_SymbolParts_swift[] = {
#embed "../../ios/modules/UIKit/SymbolParts.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_SymbolPaint_swift[] = {
#embed "../../ios/modules/UIKit/SymbolPaint.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_SymbolNames_swift[] = {
#embed "../../ios/modules/UIKit/SymbolNames.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_SymbolMoves_swift[] = {
#embed "../../ios/modules/UIKit/SymbolMoves.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_SymbolLaw_swift[] = {
#embed "../../ios/modules/UIKit/SymbolLaw.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_SymbolEffects_swift[] = {
#embed "../../ios/modules/UIKit/SymbolEffects.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Sums_swift[] = {
#embed "../../ios/modules/UIKit/Sums.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Status_swift[] = {
#embed "../../ios/modules/UIKit/Status.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Stack_swift[] = {
#embed "../../ios/modules/UIKit/Stack.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Springs_swift[] = {
#embed "../../ios/modules/UIKit/Springs.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Split_swift[] = {
#embed "../../ios/modules/UIKit/Split.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Solver_swift[] = {
#embed "../../ios/modules/UIKit/Solver.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Smaller_swift[] = {
#embed "../../ios/modules/UIKit/Smaller.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_SmallControls_swift[] = {
#embed "../../ios/modules/UIKit/SmallControls.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Slider_swift[] = {
#embed "../../ios/modules/UIKit/Slider.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_SideIndex_swift[] = {
#embed "../../ios/modules/UIKit/SideIndex.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Shortcuts_swift[] = {
#embed "../../ios/modules/UIKit/Shortcuts.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Shells_swift[] = {
#embed "../../ios/modules/UIKit/Shells.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Sheets_swift[] = {
#embed "../../ios/modules/UIKit/Sheets.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_ShareSheet_swift[] = {
#embed "../../ios/modules/UIKit/ShareSheet.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Shapes_swift[] = {
#embed "../../ios/modules/UIKit/Shapes.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Segments_swift[] = {
#embed "../../ios/modules/UIKit/Segments.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_SearchTokens_swift[] = {
#embed "../../ios/modules/UIKit/SearchTokens.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Search_swift[] = {
#embed "../../ios/modules/UIKit/Search.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Scroll_swift[] = {
#embed "../../ios/modules/UIKit/Scroll.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_ScreensMore_swift[] = {
#embed "../../ios/modules/UIKit/ScreensMore.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_ScenesMore_swift[] = {
#embed "../../ios/modules/UIKit/ScenesMore.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Scenes_swift[] = {
#embed "../../ios/modules/UIKit/Scenes.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Rtf_swift[] = {
#embed "../../ios/modules/UIKit/Rtf.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_RowSizes_swift[] = {
#embed "../../ios/modules/UIKit/RowSizes.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_RowSide_swift[] = {
#embed "../../ios/modules/UIKit/RowSide.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_RowMenus_swift[] = {
#embed "../../ios/modules/UIKit/RowMenus.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_RowFingers_swift[] = {
#embed "../../ios/modules/UIKit/RowFingers.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_RowDrag_swift[] = {
#embed "../../ios/modules/UIKit/RowDrag.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_References_swift[] = {
#embed "../../ios/modules/UIKit/References.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Pulling_swift[] = {
#embed "../../ios/modules/UIKit/Pulling.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Printing_swift[] = {
#embed "../../ios/modules/UIKit/Printing.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_PrinterNames_swift[] = {
#embed "../../ios/modules/UIKit/PrinterNames.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Pinching_swift[] = {
#embed "../../ios/modules/UIKit/Pinching.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Pictures_swift[] = {
#embed "../../ios/modules/UIKit/Pictures.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_PictureLibrary_swift[] = {
#embed "../../ios/modules/UIKit/PictureLibrary.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_PencilNames_swift[] = {
#embed "../../ios/modules/UIKit/PencilNames.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Pasting_swift[] = {
#embed "../../ios/modules/UIKit/Pasting.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_PasteValues_swift[] = {
#embed "../../ios/modules/UIKit/PasteValues.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Paper_swift[] = {
#embed "../../ios/modules/UIKit/Paper.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Pages_swift[] = {
#embed "../../ios/modules/UIKit/Pages.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_PageProgress_swift[] = {
#embed "../../ios/modules/UIKit/PageProgress.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_OwnDocuments_swift[] = {
#embed "../../ios/modules/UIKit/OwnDocuments.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_OpenApp_swift[] = {
#embed "../../ios/modules/UIKit/OpenApp.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_OlderNames_swift[] = {
#embed "../../ios/modules/UIKit/OlderNames.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_OldNames_swift[] = {
#embed "../../ios/modules/UIKit/OldNames.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_OldAlerts_swift[] = {
#embed "../../ios/modules/UIKit/OldAlerts.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Months_swift[] = {
#embed "../../ios/modules/UIKit/Months.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_MessagesAccessibility_swift[] = {
#embed "../../ios/modules/UIKit/MessagesAccessibility.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Messages_swift[] = {
#embed "../../ios/modules/UIKit/Messages.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Menus_swift[] = {
#embed "../../ios/modules/UIKit/Menus.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_MenuMore_swift[] = {
#embed "../../ios/modules/UIKit/MenuMore.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Melting_swift[] = {
#embed "../../ios/modules/UIKit/Melting.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Marked_swift[] = {
#embed "../../ios/modules/UIKit/Marked.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_MainLoop_swift[] = {
#embed "../../ios/modules/UIKit/MainLoop.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Looks_swift[] = {
#embed "../../ios/modules/UIKit/Looks.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Lines_swift[] = {
#embed "../../ios/modules/UIKit/Lines.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_LayoutSpecs_swift[] = {
#embed "../../ios/modules/UIKit/LayoutSpecs.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Keyboard_swift[] = {
#embed "../../ios/modules/UIKit/Keyboard.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_KeyTongues_swift[] = {
#embed "../../ios/modules/UIKit/KeyTongues.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_KeyMoves_swift[] = {
#embed "../../ios/modules/UIKit/KeyMoves.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Invalidating_swift[] = {
#embed "../../ios/modules/UIKit/Invalidating.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Interactions_swift[] = {
#embed "../../ios/modules/UIKit/Interactions.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Ink_swift[] = {
#embed "../../ios/modules/UIKit/Ink.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_HtmlText_swift[] = {
#embed "../../ios/modules/UIKit/HtmlText.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_HtmlTables_swift[] = {
#embed "../../ios/modules/UIKit/HtmlTables.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_HtmlStyles_swift[] = {
#embed "../../ios/modules/UIKit/HtmlStyles.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Html_swift[] = {
#embed "../../ios/modules/UIKit/Html.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Heights_swift[] = {
#embed "../../ios/modules/UIKit/Heights.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_HardEvents_swift[] = {
#embed "../../ios/modules/UIKit/HardEvents.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Handwriting_swift[] = {
#embed "../../ios/modules/UIKit/Handwriting.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Handover_swift[] = {
#embed "../../ios/modules/UIKit/Handover.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Glass_swift[] = {
#embed "../../ios/modules/UIKit/Glass.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Gestures_swift[] = {
#embed "../../ios/modules/UIKit/Gestures.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Fragments_swift[] = {
#embed "../../ios/modules/UIKit/Fragments.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_FontPicker_swift[] = {
#embed "../../ios/modules/UIKit/FontPicker.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Folding_swift[] = {
#embed "../../ios/modules/UIKit/Folding.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_FocusNames_swift[] = {
#embed "../../ios/modules/UIKit/FocusNames.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_FlowLayout_swift[] = {
#embed "../../ios/modules/UIKit/FlowLayout.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Fingers_swift[] = {
#embed "../../ios/modules/UIKit/Fingers.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Finding_swift[] = {
#embed "../../ios/modules/UIKit/Finding.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_FilePages_swift[] = {
#embed "../../ios/modules/UIKit/FilePages.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Events_swift[] = {
#embed "../../ios/modules/UIKit/Events.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Evened_swift[] = {
#embed "../../ios/modules/UIKit/Evened.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_EditMenu_swift[] = {
#embed "../../ios/modules/UIKit/EditMenu.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_EdgeEffects_swift[] = {
#embed "../../ios/modules/UIKit/EdgeEffects.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Echo_swift[] = {
#embed "../../ios/modules/UIKit/Echo.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Dynamics_swift[] = {
#embed "../../ios/modules/UIKit/Dynamics.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Drawing_swift[] = {
#embed "../../ios/modules/UIKit/Drawing.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Dragging_swift[] = {
#embed "../../ios/modules/UIKit/Dragging.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_DragFigure_swift[] = {
#embed "../../ios/modules/UIKit/DragFigure.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Documents_swift[] = {
#embed "../../ios/modules/UIKit/Documents.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_DocumentScreens_swift[] = {
#embed "../../ios/modules/UIKit/DocumentScreens.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_DocumentPicker_swift[] = {
#embed "../../ios/modules/UIKit/DocumentPicker.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_DocumentHead_swift[] = {
#embed "../../ios/modules/UIKit/DocumentHead.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Diffable_swift[] = {
#embed "../../ios/modules/UIKit/Diffable.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Controls_swift[] = {
#embed "../../ios/modules/UIKit/Controls.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Controllers_swift[] = {
#embed "../../ios/modules/UIKit/Controllers.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Content_swift[] = {
#embed "../../ios/modules/UIKit/Content.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Constraints_swift[] = {
#embed "../../ios/modules/UIKit/Constraints.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Conforms_swift[] = {
#embed "../../ios/modules/UIKit/Conforms.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Compositional_swift[] = {
#embed "../../ios/modules/UIKit/Compositional.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_ColorPicker_swift[] = {
#embed "../../ios/modules/UIKit/ColorPicker.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_CollectionTold_swift[] = {
#embed "../../ios/modules/UIKit/CollectionTold.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_CollectionSource_swift[] = {
#embed "../../ios/modules/UIKit/CollectionSource.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_CollectionLayout_swift[] = {
#embed "../../ios/modules/UIKit/CollectionLayout.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_CollectionCells_swift[] = {
#embed "../../ios/modules/UIKit/CollectionCells.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Collection_swift[] = {
#embed "../../ios/modules/UIKit/Collection.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Collation_swift[] = {
#embed "../../ios/modules/UIKit/Collation.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Coasting_swift[] = {
#embed "../../ios/modules/UIKit/Coasting.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_ChosenWords_swift[] = {
#embed "../../ios/modules/UIKit/ChosenWords.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Choosing_swift[] = {
#embed "../../ios/modules/UIKit/Choosing.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Cells_swift[] = {
#embed "../../ios/modules/UIKit/Cells.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Catalogue_swift[] = {
#embed "../../ios/modules/UIKit/Catalogue.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_CalendarView_swift[] = {
#embed "../../ios/modules/UIKit/CalendarView.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Calendar_swift[] = {
#embed "../../ios/modules/UIKit/Calendar.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_ButtonLook_swift[] = {
#embed "../../ios/modules/UIKit/ButtonLook.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Bodies_swift[] = {
#embed "../../ios/modules/UIKit/Bodies.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Boards_swift[] = {
#embed "../../ios/modules/UIKit/Boards.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_BoardViews_swift[] = {
#embed "../../ios/modules/UIKit/BoardViews.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_BoardTurns_swift[] = {
#embed "../../ios/modules/UIKit/BoardTurns.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_BoardLaunch_swift[] = {
#embed "../../ios/modules/UIKit/BoardLaunch.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_BoardFile_swift[] = {
#embed "../../ios/modules/UIKit/BoardFile.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_BoardControls_swift[] = {
#embed "../../ios/modules/UIKit/BoardControls.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_BoardControllers_swift[] = {
#embed "../../ios/modules/UIKit/BoardControllers.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_BoardCells_swift[] = {
#embed "../../ios/modules/UIKit/BoardCells.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Blocks_swift[] = {
#embed "../../ios/modules/UIKit/Blocks.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Between_swift[] = {
#embed "../../ios/modules/UIKit/Between.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_BarsMore_swift[] = {
#embed "../../ios/modules/UIKit/BarsMore.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_BarsHiding_swift[] = {
#embed "../../ios/modules/UIKit/BarsHiding.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Bars_swift[] = {
#embed "../../ios/modules/UIKit/Bars.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_BarLooks_swift[] = {
#embed "../../ios/modules/UIKit/BarLooks.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_BarItems_swift[] = {
#embed "../../ios/modules/UIKit/BarItems.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Banners_swift[] = {
#embed "../../ios/modules/UIKit/Banners.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Audits_swift[] = {
#embed "../../ios/modules/UIKit/Audits.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_AskedApp_swift[] = {
#embed "../../ios/modules/UIKit/AskedApp.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Around_swift[] = {
#embed "../../ios/modules/UIKit/Around.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Archives_swift[] = {
#embed "../../ios/modules/UIKit/Archives.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Application_swift[] = {
#embed "../../ios/modules/UIKit/Application.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Appearing_swift[] = {
#embed "../../ios/modules/UIKit/Appearing.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Animators_swift[] = {
#embed "../../ios/modules/UIKit/Animators.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Animating_swift[] = {
#embed "../../ios/modules/UIKit/Animating.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_ActivityItems_swift[] = {
#embed "../../ios/modules/UIKit/ActivityItems.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_AccessibilityNames_swift[] = {
#embed "../../ios/modules/UIKit/AccessibilityNames.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_AccessibilityMore_swift[] = {
#embed "../../ios/modules/UIKit/AccessibilityMore.swift" suffix(,)
10};
IN_A_ROW modules_UIKit_Accessibility_swift[] = {
#embed "../../ios/modules/UIKit/Accessibility.swift" suffix(,)
10};
IN_A_ROW modules_Translation_Translation_swift[] = {
#embed "../../ios/modules/Translation/Translation.swift" suffix(,)
10};
IN_A_ROW modules_TipKit_Views_swift[] = {
#embed "../../ios/modules/TipKit/Views.swift" suffix(,)
10};
IN_A_ROW modules_TipKit_Tips_swift[] = {
#embed "../../ios/modules/TipKit/Tips.swift" suffix(,)
10};
IN_A_ROW modules_Testing_Traits_swift[] = {
#embed "../../ios/modules/Testing/Traits.swift" suffix(,)
10};
IN_A_ROW modules_Testing_Tests_swift[] = {
#embed "../../ios/modules/Testing/Tests.swift" suffix(,)
10};
IN_A_ROW modules_Testing_Testing_swift[] = {
#embed "../../ios/modules/Testing/Testing.swift" suffix(,)
10};
IN_A_ROW modules_Testing_Running_swift[] = {
#embed "../../ios/modules/Testing/Running.swift" suffix(,)
10};
IN_A_ROW modules_Testing_Exits_swift[] = {
#embed "../../ios/modules/Testing/Exits.swift" suffix(,)
10};
IN_A_ROW modules_Testing_Attachments_swift[] = {
#embed "../../ios/modules/Testing/Attachments.swift" suffix(,)
10};
IN_A_ROW modules_SystemConfiguration_Reachability_swift[] = {
#embed "../../ios/modules/SystemConfiguration/Reachability.swift" suffix(,)
10};
IN_A_ROW modules_SystemConfiguration_CaptiveNetwork_swift[] = {
#embed "../../ios/modules/SystemConfiguration/CaptiveNetwork.swift" suffix(,)
10};
IN_A_ROW modules_Symbols_Effects_swift[] = {
#embed "../../ios/modules/Symbols/Effects.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Zooming_swift[] = {
#embed "../../ios/modules/SwiftUI/Zooming.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Worth_swift[] = {
#embed "../../ios/modules/SwiftUI/Worth.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Words_swift[] = {
#embed "../../ios/modules/SwiftUI/Words.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Wheels_swift[] = {
#embed "../../ios/modules/SwiftUI/Wheels.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Views_swift[] = {
#embed "../../ios/modules/SwiftUI/Views.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Variants_swift[] = {
#embed "../../ios/modules/SwiftUI/Variants.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Values_swift[] = {
#embed "../../ios/modules/SwiftUI/Values.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_TypedPayload_swift[] = {
#embed "../../ios/modules/SwiftUI/TypedPayload.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Tree_swift[] = {
#embed "../../ios/modules/SwiftUI/Tree.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Touching_swift[] = {
#embed "../../ios/modules/SwiftUI/Touching.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Titles_swift[] = {
#embed "../../ios/modules/SwiftUI/Titles.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Ticks_swift[] = {
#embed "../../ios/modules/SwiftUI/Ticks.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Text_swift[] = {
#embed "../../ios/modules/SwiftUI/Text.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Tabs_swift[] = {
#embed "../../ios/modules/SwiftUI/Tabs.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Tables_swift[] = {
#embed "../../ios/modules/SwiftUI/Tables.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_TabContents_swift[] = {
#embed "../../ios/modules/SwiftUI/TabContents.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_SystemFormats_swift[] = {
#embed "../../ios/modules/SwiftUI/SystemFormats.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Symbols_swift[] = {
#embed "../../ios/modules/SwiftUI/Symbols.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Surroundings_swift[] = {
#embed "../../ios/modules/SwiftUI/Surroundings.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Styles_swift[] = {
#embed "../../ios/modules/SwiftUI/Styles.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_State_swift[] = {
#embed "../../ios/modules/SwiftUI/State.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Stacks_swift[] = {
#embed "../../ios/modules/SwiftUI/Stacks.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Stacked_swift[] = {
#embed "../../ios/modules/SwiftUI/Stacked.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Springs_swift[] = {
#embed "../../ios/modules/SwiftUI/Springs.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Speaking_swift[] = {
#embed "../../ios/modules/SwiftUI/Speaking.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Spacing_swift[] = {
#embed "../../ios/modules/SwiftUI/Spacing.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Sides_swift[] = {
#embed "../../ios/modules/SwiftUI/Sides.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Shells_swift[] = {
#embed "../../ios/modules/SwiftUI/Shells.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Shapes_swift[] = {
#embed "../../ios/modules/SwiftUI/Shapes.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Sessions_swift[] = {
#embed "../../ios/modules/SwiftUI/Sessions.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Searching_swift[] = {
#embed "../../ios/modules/SwiftUI/Searching.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Scrolling_swift[] = {
#embed "../../ios/modules/SwiftUI/Scrolling.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_SavedPath_swift[] = {
#embed "../../ios/modules/SwiftUI/SavedPath.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Rows_swift[] = {
#embed "../../ios/modules/SwiftUI/Rows.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Resources_swift[] = {
#embed "../../ios/modules/SwiftUI/Resources.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Reshaped_swift[] = {
#embed "../../ios/modules/SwiftUI/Reshaped.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Reordering_swift[] = {
#embed "../../ios/modules/SwiftUI/Reordering.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Recognizers_swift[] = {
#embed "../../ios/modules/SwiftUI/Recognizers.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Pressing_swift[] = {
#embed "../../ios/modules/SwiftUI/Pressing.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Presenting_swift[] = {
#embed "../../ios/modules/SwiftUI/Presenting.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Pinning_swift[] = {
#embed "../../ios/modules/SwiftUI/Pinning.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Picked_swift[] = {
#embed "../../ios/modules/SwiftUI/Picked.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Phases_swift[] = {
#embed "../../ios/modules/SwiftUI/Phases.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Parts_swift[] = {
#embed "../../ios/modules/SwiftUI/Parts.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Outlines_swift[] = {
#embed "../../ios/modules/SwiftUI/Outlines.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Opening_swift[] = {
#embed "../../ios/modules/SwiftUI/Opening.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Older_swift[] = {
#embed "../../ios/modules/SwiftUI/Older.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Nodes_swift[] = {
#embed "../../ios/modules/SwiftUI/Nodes.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Newer_swift[] = {
#embed "../../ios/modules/SwiftUI/Newer.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Moving_swift[] = {
#embed "../../ios/modules/SwiftUI/Moving.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Modifiers_swift[] = {
#embed "../../ios/modules/SwiftUI/Modifiers.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Meshes_swift[] = {
#embed "../../ios/modules/SwiftUI/Meshes.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Menus_swift[] = {
#embed "../../ios/modules/SwiftUI/Menus.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Margins_swift[] = {
#embed "../../ios/modules/SwiftUI/Margins.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Looks_swift[] = {
#embed "../../ios/modules/SwiftUI/Looks.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_LiveText_swift[] = {
#embed "../../ios/modules/SwiftUI/LiveText.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Letters_swift[] = {
#embed "../../ios/modules/SwiftUI/Letters.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Lent_swift[] = {
#embed "../../ios/modules/SwiftUI/Lent.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Lazy_swift[] = {
#embed "../../ios/modules/SwiftUI/Lazy.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Layout_swift[] = {
#embed "../../ios/modules/SwiftUI/Layout.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_KitValues_swift[] = {
#embed "../../ios/modules/SwiftUI/KitValues.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Keys_swift[] = {
#embed "../../ios/modules/SwiftUI/Keys.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Keeping_swift[] = {
#embed "../../ios/modules/SwiftUI/Keeping.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_ItemMenus_swift[] = {
#embed "../../ios/modules/SwiftUI/ItemMenus.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Inserting_swift[] = {
#embed "../../ios/modules/SwiftUI/Inserting.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Inputs_swift[] = {
#embed "../../ios/modules/SwiftUI/Inputs.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Hosted_swift[] = {
#embed "../../ios/modules/SwiftUI/Hosted.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Host_swift[] = {
#embed "../../ios/modules/SwiftUI/Host.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Graphics_swift[] = {
#embed "../../ios/modules/SwiftUI/Graphics.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Glass_swift[] = {
#embed "../../ios/modules/SwiftUI/Glass.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Gestures_swift[] = {
#embed "../../ios/modules/SwiftUI/Gestures.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Gauges_swift[] = {
#embed "../../ios/modules/SwiftUI/Gauges.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Formatting_swift[] = {
#embed "../../ios/modules/SwiftUI/Formatting.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Focusing_swift[] = {
#embed "../../ios/modules/SwiftUI/Focusing.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Finer_swift[] = {
#embed "../../ios/modules/SwiftUI/Finer.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Filing_swift[] = {
#embed "../../ios/modules/SwiftUI/Filing.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Fields_swift[] = {
#embed "../../ios/modules/SwiftUI/Fields.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Editable_swift[] = {
#embed "../../ios/modules/SwiftUI/Editable.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Edges_swift[] = {
#embed "../../ios/modules/SwiftUI/Edges.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Drawing_swift[] = {
#embed "../../ios/modules/SwiftUI/Drawing.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Dragging_swift[] = {
#embed "../../ios/modules/SwiftUI/Dragging.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Doing_swift[] = {
#embed "../../ios/modules/SwiftUI/Doing.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Controls_swift[] = {
#embed "../../ios/modules/SwiftUI/Controls.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Containers_swift[] = {
#embed "../../ios/modules/SwiftUI/Containers.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Concentric_swift[] = {
#embed "../../ios/modules/SwiftUI/Concentric.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Columns_swift[] = {
#embed "../../ios/modules/SwiftUI/Columns.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Clips_swift[] = {
#embed "../../ios/modules/SwiftUI/Clips.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Chosen_swift[] = {
#embed "../../ios/modules/SwiftUI/Chosen.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Choosing_swift[] = {
#embed "../../ios/modules/SwiftUI/Choosing.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Carrying_swift[] = {
#embed "../../ios/modules/SwiftUI/Carrying.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Brighter_swift[] = {
#embed "../../ios/modules/SwiftUI/Brighter.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Bridge_swift[] = {
#embed "../../ios/modules/SwiftUI/Bridge.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Boxes_swift[] = {
#embed "../../ios/modules/SwiftUI/Boxes.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Bars_swift[] = {
#embed "../../ios/modules/SwiftUI/Bars.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_AsyncImage_swift[] = {
#embed "../../ios/modules/SwiftUI/AsyncImage.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Asking_swift[] = {
#embed "../../ios/modules/SwiftUI/Asking.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Arranged_swift[] = {
#embed "../../ios/modules/SwiftUI/Arranged.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Animation_swift[] = {
#embed "../../ios/modules/SwiftUI/Animation.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Alerting_swift[] = {
#embed "../../ios/modules/SwiftUI/Alerting.swift" suffix(,)
10};
IN_A_ROW modules_SwiftUI_Accessibility_swift[] = {
#embed "../../ios/modules/SwiftUI/Accessibility.swift" suffix(,)
10};
IN_A_ROW modules_SwiftData_Schema_swift[] = {
#embed "../../ios/modules/SwiftData/Schema.swift" suffix(,)
10};
IN_A_ROW modules_SwiftData_Observer_swift[] = {
#embed "../../ios/modules/SwiftData/Observer.swift" suffix(,)
10};
IN_A_ROW modules_SwiftData_Model_swift[] = {
#embed "../../ios/modules/SwiftData/Model.swift" suffix(,)
10};
IN_A_ROW modules_SwiftData_History_swift[] = {
#embed "../../ios/modules/SwiftData/History.swift" suffix(,)
10};
IN_A_ROW modules_SwiftData_DataStore_swift[] = {
#embed "../../ios/modules/SwiftData/DataStore.swift" suffix(,)
10};
IN_A_ROW modules_SwiftData_Context_swift[] = {
#embed "../../ios/modules/SwiftData/Context.swift" suffix(,)
10};
IN_A_ROW modules_SwiftData_Container_swift[] = {
#embed "../../ios/modules/SwiftData/Container.swift" suffix(,)
10};
IN_A_ROW modules_StoreKitTest_StoreKitTest_swift[] = {
#embed "../../ios/modules/StoreKitTest/StoreKitTest.swift" suffix(,)
10};
IN_A_ROW modules_StoreKit_Views_swift[] = {
#embed "../../ios/modules/StoreKit/Views.swift" suffix(,)
10};
IN_A_ROW modules_StoreKit_Shop_swift[] = {
#embed "../../ios/modules/StoreKit/Shop.swift" suffix(,)
10};
IN_A_ROW modules_StoreKit_Product_swift[] = {
#embed "../../ios/modules/StoreKit/Product.swift" suffix(,)
10};
IN_A_ROW modules_StoreKit_Plans_swift[] = {
#embed "../../ios/modules/StoreKit/Plans.swift" suffix(,)
10};
IN_A_ROW modules_StoreKit_Outside_swift[] = {
#embed "../../ios/modules/StoreKit/Outside.swift" suffix(,)
10};
IN_A_ROW modules_StoreKit_Older_swift[] = {
#embed "../../ios/modules/StoreKit/Older.swift" suffix(,)
10};
IN_A_ROW modules_StoreKit_Ads_swift[] = {
#embed "../../ios/modules/StoreKit/Ads.swift" suffix(,)
10};
IN_A_ROW modules_SpriteKit_Tiles_swift[] = {
#embed "../../ios/modules/SpriteKit/Tiles.swift" suffix(,)
10};
IN_A_ROW modules_SpriteKit_Textures_swift[] = {
#embed "../../ios/modules/SpriteKit/Textures.swift" suffix(,)
10};
IN_A_ROW modules_SpriteKit_Sprites_swift[] = {
#embed "../../ios/modules/SpriteKit/Sprites.swift" suffix(,)
10};
IN_A_ROW modules_SpriteKit_Solver_swift[] = {
#embed "../../ios/modules/SpriteKit/Solver.swift" suffix(,)
10};
IN_A_ROW modules_SpriteKit_Scene_swift[] = {
#embed "../../ios/modules/SpriteKit/Scene.swift" suffix(,)
10};
IN_A_ROW modules_SpriteKit_Physics_swift[] = {
#embed "../../ios/modules/SpriteKit/Physics.swift" suffix(,)
10};
IN_A_ROW modules_SpriteKit_Node_swift[] = {
#embed "../../ios/modules/SpriteKit/Node.swift" suffix(,)
10};
IN_A_ROW modules_SpriteKit_Emitter_swift[] = {
#embed "../../ios/modules/SpriteKit/Emitter.swift" suffix(,)
10};
IN_A_ROW modules_SpriteKit_Constraints_swift[] = {
#embed "../../ios/modules/SpriteKit/Constraints.swift" suffix(,)
10};
IN_A_ROW modules_SpriteKit_Archive_swift[] = {
#embed "../../ios/modules/SpriteKit/Archive.swift" suffix(,)
10};
IN_A_ROW modules_SpriteKit_Actions_swift[] = {
#embed "../../ios/modules/SpriteKit/Actions.swift" suffix(,)
10};
IN_A_ROW modules_Speech_Speech_swift[] = {
#embed "../../ios/modules/Speech/Speech.swift" suffix(,)
10};
IN_A_ROW modules_Spatial_Spatial_swift[] = {
#embed "../../ios/modules/Spatial/Spatial.swift" suffix(,)
10};
IN_A_ROW modules_SoundAnalysis_SoundAnalysis_swift[] = {
#embed "../../ios/modules/SoundAnalysis/SoundAnalysis.swift" suffix(,)
10};
IN_A_ROW modules_Social_Social_swift[] = {
#embed "../../ios/modules/Social/Social.swift" suffix(,)
10};
IN_A_ROW modules_ShazamKit_ShazamKit_swift[] = {
#embed "../../ios/modules/ShazamKit/ShazamKit.swift" suffix(,)
10};
IN_A_ROW modules_SharedWithYou_SharedWithYou_swift[] = {
#embed "../../ios/modules/SharedWithYou/SharedWithYou.swift" suffix(,)
10};
IN_A_ROW modules_SensitiveContentAnalysis_SensitiveContentAnalysis_swift[] = {
#embed "../../ios/modules/SensitiveContentAnalysis/SensitiveContentAnalysis.swift" suffix(,)
10};
IN_A_ROW modules_Security_Security_swift[] = {
#embed "../../ios/modules/Security/Security.swift" suffix(,)
10};
IN_A_ROW modules_SceneKit_View_swift[] = {
#embed "../../ios/modules/SceneKit/View.swift" suffix(,)
10};
IN_A_ROW modules_SceneKit_Vectors_swift[] = {
#embed "../../ios/modules/SceneKit/Vectors.swift" suffix(,)
10};
IN_A_ROW modules_SceneKit_Texture_swift[] = {
#embed "../../ios/modules/SceneKit/Texture.swift" suffix(,)
10};
IN_A_ROW modules_SceneKit_Shapes_swift[] = {
#embed "../../ios/modules/SceneKit/Shapes.swift" suffix(,)
10};
IN_A_ROW modules_SceneKit_Scene_swift[] = {
#embed "../../ios/modules/SceneKit/Scene.swift" suffix(,)
10};
IN_A_ROW modules_SceneKit_Room_swift[] = {
#embed "../../ios/modules/SceneKit/Room.swift" suffix(,)
10};
IN_A_ROW modules_SceneKit_Paint_swift[] = {
#embed "../../ios/modules/SceneKit/Paint.swift" suffix(,)
10};
IN_A_ROW modules_SceneKit_Node_swift[] = {
#embed "../../ios/modules/SceneKit/Node.swift" suffix(,)
10};
IN_A_ROW modules_SceneKit_Moves_swift[] = {
#embed "../../ios/modules/SceneKit/Moves.swift" suffix(,)
10};
IN_A_ROW modules_SceneKit_Materials_swift[] = {
#embed "../../ios/modules/SceneKit/Materials.swift" suffix(,)
10};
IN_A_ROW modules_SceneKit_Geometry_swift[] = {
#embed "../../ios/modules/SceneKit/Geometry.swift" suffix(,)
10};
IN_A_ROW modules_SceneKit_Files_swift[] = {
#embed "../../ios/modules/SceneKit/Files.swift" suffix(,)
10};
IN_A_ROW modules_SceneKit_Brush_swift[] = {
#embed "../../ios/modules/SceneKit/Brush.swift" suffix(,)
10};
IN_A_ROW modules_SceneKit_Actions_swift[] = {
#embed "../../ios/modules/SceneKit/Actions.swift" suffix(,)
10};
IN_A_ROW modules_SafetyKit_SafetyKit_swift[] = {
#embed "../../ios/modules/SafetyKit/SafetyKit.swift" suffix(,)
10};
IN_A_ROW modules_SafariServices_SafariServices_swift[] = {
#embed "../../ios/modules/SafariServices/SafariServices.swift" suffix(,)
10};
IN_A_ROW modules_SafariServices_PageScreen_swift[] = {
#embed "../../ios/modules/SafariServices/PageScreen.swift" suffix(,)
10};
IN_A_ROW modules_RoomPlan_RoomPlan_swift[] = {
#embed "../../ios/modules/RoomPlan/RoomPlan.swift" suffix(,)
10};
IN_A_ROW modules_ReplayKit_ReplayKit_swift[] = {
#embed "../../ios/modules/ReplayKit/ReplayKit.swift" suffix(,)
10};
IN_A_ROW modules_RealityKit_View_swift[] = {
#embed "../../ios/modules/RealityKit/View.swift" suffix(,)
10};
IN_A_ROW modules_RealityKit_Values_swift[] = {
#embed "../../ios/modules/RealityKit/Values.swift" suffix(,)
10};
IN_A_ROW modules_RealityKit_Shapes_swift[] = {
#embed "../../ios/modules/RealityKit/Shapes.swift" suffix(,)
10};
IN_A_ROW modules_RealityKit_Scene_swift[] = {
#embed "../../ios/modules/RealityKit/Scene.swift" suffix(,)
10};
IN_A_ROW modules_RealityKit_Renderer_swift[] = {
#embed "../../ios/modules/RealityKit/Renderer.swift" suffix(,)
10};
IN_A_ROW modules_RealityKit_Parts_swift[] = {
#embed "../../ios/modules/RealityKit/Parts.swift" suffix(,)
10};
IN_A_ROW modules_RealityKit_Painter_swift[] = {
#embed "../../ios/modules/RealityKit/Painter.swift" suffix(,)
10};
IN_A_ROW modules_RealityKit_Meshes_swift[] = {
#embed "../../ios/modules/RealityKit/Meshes.swift" suffix(,)
10};
IN_A_ROW modules_RealityKit_Materials_swift[] = {
#embed "../../ios/modules/RealityKit/Materials.swift" suffix(,)
10};
IN_A_ROW modules_RealityKit_LowLevel_swift[] = {
#embed "../../ios/modules/RealityKit/LowLevel.swift" suffix(,)
10};
IN_A_ROW modules_RealityKit_Load_swift[] = {
#embed "../../ios/modules/RealityKit/Load.swift" suffix(,)
10};
IN_A_ROW modules_RealityKit_Entities_swift[] = {
#embed "../../ios/modules/RealityKit/Entities.swift" suffix(,)
10};
IN_A_ROW modules_RealityKit_Animation_swift[] = {
#embed "../../ios/modules/RealityKit/Animation.swift" suffix(,)
10};
IN_A_ROW modules_QuickLookThumbnailing_QuickLookThumbnailing_swift[] = {
#embed "../../ios/modules/QuickLookThumbnailing/QuickLookThumbnailing.swift" suffix(,)
10};
IN_A_ROW modules_QuickLook_QuickLook_swift[] = {
#embed "../../ios/modules/QuickLook/QuickLook.swift" suffix(,)
10};
IN_A_ROW modules_QuartzCore_Tiles_swift[] = {
#embed "../../ios/modules/QuartzCore/Tiles.swift" suffix(,)
10};
IN_A_ROW modules_QuartzCore_Names_swift[] = {
#embed "../../ios/modules/QuartzCore/Names.swift" suffix(,)
10};
IN_A_ROW modules_QuartzCore_Movement_swift[] = {
#embed "../../ios/modules/QuartzCore/Movement.swift" suffix(,)
10};
IN_A_ROW modules_QuartzCore_Metal_swift[] = {
#embed "../../ios/modules/QuartzCore/Metal.swift" suffix(,)
10};
IN_A_ROW modules_QuartzCore_Layers_swift[] = {
#embed "../../ios/modules/QuartzCore/Layers.swift" suffix(,)
10};
IN_A_ROW modules_QuartzCore_Kinds_swift[] = {
#embed "../../ios/modules/QuartzCore/Kinds.swift" suffix(,)
10};
IN_A_ROW modules_QuartzCore_Emitters_swift[] = {
#embed "../../ios/modules/QuartzCore/Emitters.swift" suffix(,)
10};
IN_A_ROW modules_QuartzCore_Drawing_swift[] = {
#embed "../../ios/modules/QuartzCore/Drawing.swift" suffix(,)
10};
IN_A_ROW modules_QuartzCore_Curl_swift[] = {
#embed "../../ios/modules/QuartzCore/Curl.swift" suffix(,)
10};
IN_A_ROW modules_QuartzCore_Archive_swift[] = {
#embed "../../ios/modules/QuartzCore/Archive.swift" suffix(,)
10};
IN_A_ROW modules_QuartzCore_Animations_swift[] = {
#embed "../../ios/modules/QuartzCore/Animations.swift" suffix(,)
10};
IN_A_ROW modules_PushToTalk_PushToTalk_swift[] = {
#embed "../../ios/modules/PushToTalk/PushToTalk.swift" suffix(,)
10};
IN_A_ROW modules_PushKit_PushKit_swift[] = {
#embed "../../ios/modules/PushKit/PushKit.swift" suffix(,)
10};
IN_A_ROW modules_PhotosUI_PhotosUI_swift[] = {
#embed "../../ios/modules/PhotosUI/PhotosUI.swift" suffix(,)
10};
IN_A_ROW modules_PhotosUI_Library_swift[] = {
#embed "../../ios/modules/PhotosUI/Library.swift" suffix(,)
10};
IN_A_ROW modules_PhotosUI_Albums_swift[] = {
#embed "../../ios/modules/PhotosUI/Albums.swift" suffix(,)
10};
IN_A_ROW modules_Photos_Story_swift[] = {
#embed "../../ios/modules/Photos/Story.swift" suffix(,)
10};
IN_A_ROW modules_Photos_Rest_swift[] = {
#embed "../../ios/modules/Photos/Rest.swift" suffix(,)
10};
IN_A_ROW modules_Photos_Photos_swift[] = {
#embed "../../ios/modules/Photos/Photos.swift" suffix(,)
10};
IN_A_ROW modules_Photos_Images_swift[] = {
#embed "../../ios/modules/Photos/Images.swift" suffix(,)
10};
IN_A_ROW modules_Photos_Folders_swift[] = {
#embed "../../ios/modules/Photos/Folders.swift" suffix(,)
10};
IN_A_ROW modules_Photos_Changes_swift[] = {
#embed "../../ios/modules/Photos/Changes.swift" suffix(,)
10};
IN_A_ROW modules_PencilKit_Tools_swift[] = {
#embed "../../ios/modules/PencilKit/Tools.swift" suffix(,)
10};
IN_A_ROW modules_PencilKit_Drawing_swift[] = {
#embed "../../ios/modules/PencilKit/Drawing.swift" suffix(,)
10};
IN_A_ROW modules_PencilKit_Canvas_swift[] = {
#embed "../../ios/modules/PencilKit/Canvas.swift" suffix(,)
10};
IN_A_ROW modules_PassKit_Payments_swift[] = {
#embed "../../ios/modules/PassKit/Payments.swift" suffix(,)
10};
IN_A_ROW modules_PassKit_Passes_swift[] = {
#embed "../../ios/modules/PassKit/Passes.swift" suffix(,)
10};
IN_A_ROW modules_PDFKit_Writing_swift[] = {
#embed "../../ios/modules/PDFKit/Writing.swift" suffix(,)
10};
IN_A_ROW modules_PDFKit_Words_swift[] = {
#embed "../../ios/modules/PDFKit/Words.swift" suffix(,)
10};
IN_A_ROW modules_PDFKit_View_swift[] = {
#embed "../../ios/modules/PDFKit/View.swift" suffix(,)
10};
IN_A_ROW modules_PDFKit_Selection_swift[] = {
#embed "../../ios/modules/PDFKit/Selection.swift" suffix(,)
10};
IN_A_ROW modules_PDFKit_Page_swift[] = {
#embed "../../ios/modules/PDFKit/Page.swift" suffix(,)
10};
IN_A_ROW modules_PDFKit_Outline_swift[] = {
#embed "../../ios/modules/PDFKit/Outline.swift" suffix(,)
10};
IN_A_ROW modules_PDFKit_Names_swift[] = {
#embed "../../ios/modules/PDFKit/Names.swift" suffix(,)
10};
IN_A_ROW modules_PDFKit_Document_swift[] = {
#embed "../../ios/modules/PDFKit/Document.swift" suffix(,)
10};
IN_A_ROW modules_PDFKit_Annotation_swift[] = {
#embed "../../ios/modules/PDFKit/Annotation.swift" suffix(,)
10};
IN_A_ROW modules_NotificationCenter_NotificationCenter_swift[] = {
#embed "../../ios/modules/NotificationCenter/NotificationCenter.swift" suffix(,)
10};
IN_A_ROW modules_NetworkExtension_WebFilters_swift[] = {
#embed "../../ios/modules/NetworkExtension/WebFilters.swift" suffix(,)
10};
IN_A_ROW modules_NetworkExtension_VPN_swift[] = {
#embed "../../ios/modules/NetworkExtension/VPN.swift" suffix(,)
10};
IN_A_ROW modules_NetworkExtension_Tunnels_swift[] = {
#embed "../../ios/modules/NetworkExtension/Tunnels.swift" suffix(,)
10};
IN_A_ROW modules_NetworkExtension_Providers_swift[] = {
#embed "../../ios/modules/NetworkExtension/Providers.swift" suffix(,)
10};
IN_A_ROW modules_NetworkExtension_Parts_swift[] = {
#embed "../../ios/modules/NetworkExtension/Parts.swift" suffix(,)
10};
IN_A_ROW modules_NetworkExtension_Managers_swift[] = {
#embed "../../ios/modules/NetworkExtension/Managers.swift" suffix(,)
10};
IN_A_ROW modules_NetworkExtension_Hotspot_swift[] = {
#embed "../../ios/modules/NetworkExtension/Hotspot.swift" suffix(,)
10};
IN_A_ROW modules_NetworkExtension_Filters_swift[] = {
#embed "../../ios/modules/NetworkExtension/Filters.swift" suffix(,)
10};
IN_A_ROW modules_Network_WebSocket_swift[] = {
#embed "../../ios/modules/Network/WebSocket.swift" suffix(,)
10};
IN_A_ROW modules_Network_TXTRecordDecoder_swift[] = {
#embed "../../ios/modules/Network/TXTRecordDecoder.swift" suffix(,)
10};
IN_A_ROW modules_Network_TLS_swift[] = {
#embed "../../ios/modules/Network/TLS.swift" suffix(,)
10};
IN_A_ROW modules_Network_Stacks_swift[] = {
#embed "../../ios/modules/Network/Stacks.swift" suffix(,)
10};
IN_A_ROW modules_Network_Reports_swift[] = {
#embed "../../ios/modules/Network/Reports.swift" suffix(,)
10};
IN_A_ROW modules_Network_QUIC_swift[] = {
#embed "../../ios/modules/Network/QUIC.swift" suffix(,)
10};
IN_A_ROW modules_Network_Proxies_swift[] = {
#embed "../../ios/modules/Network/Proxies.swift" suffix(,)
10};
IN_A_ROW modules_Network_Network_swift[] = {
#embed "../../ios/modules/Network/Network.swift" suffix(,)
10};
IN_A_ROW modules_Network_Group_swift[] = {
#embed "../../ios/modules/Network/Group.swift" suffix(,)
10};
IN_A_ROW modules_Network_Framer_swift[] = {
#embed "../../ios/modules/Network/Framer.swift" suffix(,)
10};
IN_A_ROW modules_Network_Connection_swift[] = {
#embed "../../ios/modules/Network/Connection.swift" suffix(,)
10};
IN_A_ROW modules_Network_Channel_swift[] = {
#embed "../../ios/modules/Network/Channel.swift" suffix(,)
10};
IN_A_ROW modules_Network_C_swift[] = {
#embed "../../ios/modules/Network/C.swift" suffix(,)
10};
IN_A_ROW modules_Network_Browser_swift[] = {
#embed "../../ios/modules/Network/Browser.swift" suffix(,)
10};
IN_A_ROW modules_NearbyInteraction_NearbyInteraction_swift[] = {
#embed "../../ios/modules/NearbyInteraction/NearbyInteraction.swift" suffix(,)
10};
IN_A_ROW modules_NaturalLanguage_Tokens_swift[] = {
#embed "../../ios/modules/NaturalLanguage/Tokens.swift" suffix(,)
10};
IN_A_ROW modules_NaturalLanguage_NaturalLanguage_swift[] = {
#embed "../../ios/modules/NaturalLanguage/NaturalLanguage.swift" suffix(,)
10};
IN_A_ROW modules_NaturalLanguage_Models_swift[] = {
#embed "../../ios/modules/NaturalLanguage/Models.swift" suffix(,)
10};
IN_A_ROW modules_MusicKit_MusicKit_swift[] = {
#embed "../../ios/modules/MusicKit/MusicKit.swift" suffix(,)
10};
IN_A_ROW modules_MultipeerConnectivity_Session_swift[] = {
#embed "../../ios/modules/MultipeerConnectivity/Session.swift" suffix(,)
10};
IN_A_ROW modules_MultipeerConnectivity_Peers_swift[] = {
#embed "../../ios/modules/MultipeerConnectivity/Peers.swift" suffix(,)
10};
IN_A_ROW modules_MultipeerConnectivity_Nearby_swift[] = {
#embed "../../ios/modules/MultipeerConnectivity/Nearby.swift" suffix(,)
10};
IN_A_ROW modules_MultipeerConnectivity_Browser_swift[] = {
#embed "../../ios/modules/MultipeerConnectivity/Browser.swift" suffix(,)
10};
IN_A_ROW modules_ModelIO_Shapes_swift[] = {
#embed "../../ios/modules/ModelIO/Shapes.swift" suffix(,)
10};
IN_A_ROW modules_ModelIO_Objects_swift[] = {
#embed "../../ios/modules/ModelIO/Objects.swift" suffix(,)
10};
IN_A_ROW modules_ModelIO_Mesh_swift[] = {
#embed "../../ios/modules/ModelIO/Mesh.swift" suffix(,)
10};
IN_A_ROW modules_ModelIO_Material_swift[] = {
#embed "../../ios/modules/ModelIO/Material.swift" suffix(,)
10};
IN_A_ROW modules_ModelIO_Kinds_swift[] = {
#embed "../../ios/modules/ModelIO/Kinds.swift" suffix(,)
10};
IN_A_ROW modules_ModelIO_Files_swift[] = {
#embed "../../ios/modules/ModelIO/Files.swift" suffix(,)
10};
IN_A_ROW modules_ModelIO_Buffers_swift[] = {
#embed "../../ios/modules/ModelIO/Buffers.swift" suffix(,)
10};
IN_A_ROW modules_ModelIO_Asset_swift[] = {
#embed "../../ios/modules/ModelIO/Asset.swift" suffix(,)
10};
IN_A_ROW modules_MobileCoreServices_MobileCoreServices_swift[] = {
#embed "../../ios/modules/MobileCoreServices/MobileCoreServices.swift" suffix(,)
10};
IN_A_ROW modules_MetricKit_MetricKit_swift[] = {
#embed "../../ios/modules/MetricKit/MetricKit.swift" suffix(,)
10};
IN_A_ROW modules_MetalPerformanceShaders_MetalPerformanceShaders_swift[] = {
#embed "../../ios/modules/MetalPerformanceShaders/MetalPerformanceShaders.swift" suffix(,)
10};
IN_A_ROW modules_MetalKit_MetalKit_swift[] = {
#embed "../../ios/modules/MetalKit/MetalKit.swift" suffix(,)
10};
IN_A_ROW modules_Metal_Processor_swift[] = {
#embed "../../ios/modules/Metal/Processor.swift" suffix(,)
10};
IN_A_ROW modules_Metal_Metal_swift[] = {
#embed "../../ios/modules/Metal/Metal.swift" suffix(,)
10};
IN_A_ROW modules_Messages_Messages_swift[] = {
#embed "../../ios/modules/Messages/Messages.swift" suffix(,)
10};
IN_A_ROW modules_MessageUI_MessageUI_swift[] = {
#embed "../../ios/modules/MessageUI/MessageUI.swift" suffix(,)
10};
IN_A_ROW modules_MediaPlayer_Player_swift[] = {
#embed "../../ios/modules/MediaPlayer/Player.swift" suffix(,)
10};
IN_A_ROW modules_MediaPlayer_NowPlaying_swift[] = {
#embed "../../ios/modules/MediaPlayer/NowPlaying.swift" suffix(,)
10};
IN_A_ROW modules_MediaPlayer_Library_swift[] = {
#embed "../../ios/modules/MediaPlayer/Library.swift" suffix(,)
10};
IN_A_ROW modules_MediaAccessibility_MediaAccessibility_swift[] = {
#embed "../../ios/modules/MediaAccessibility/MediaAccessibility.swift" suffix(,)
10};
IN_A_ROW modules_MapKit_Shapes_swift[] = {
#embed "../../ios/modules/MapKit/Shapes.swift" suffix(,)
10};
IN_A_ROW modules_MapKit_Services_swift[] = {
#embed "../../ios/modules/MapKit/Services.swift" suffix(,)
10};
IN_A_ROW modules_MapKit_Renderers_swift[] = {
#embed "../../ios/modules/MapKit/Renderers.swift" suffix(,)
10};
IN_A_ROW modules_MapKit_Places_swift[] = {
#embed "../../ios/modules/MapKit/Places.swift" suffix(,)
10};
IN_A_ROW modules_MapKit_MapView_swift[] = {
#embed "../../ios/modules/MapKit/MapView.swift" suffix(,)
10};
IN_A_ROW modules_MapKit_MapContent_swift[] = {
#embed "../../ios/modules/MapKit/MapContent.swift" suffix(,)
10};
IN_A_ROW modules_MapKit_Map_swift[] = {
#embed "../../ios/modules/MapKit/Map.swift" suffix(,)
10};
IN_A_ROW modules_MapKit_Geometry_swift[] = {
#embed "../../ios/modules/MapKit/Geometry.swift" suffix(,)
10};
IN_A_ROW modules_MapKit_Controls_swift[] = {
#embed "../../ios/modules/MapKit/Controls.swift" suffix(,)
10};
IN_A_ROW modules_MapKit_Camera_swift[] = {
#embed "../../ios/modules/MapKit/Camera.swift" suffix(,)
10};
IN_A_ROW modules_MapKit_AnnotationViews_swift[] = {
#embed "../../ios/modules/MapKit/AnnotationViews.swift" suffix(,)
10};
IN_A_ROW modules_ManagedSettings_ManagedSettings_swift[] = {
#embed "../../ios/modules/ManagedSettings/ManagedSettings.swift" suffix(,)
10};
IN_A_ROW modules_MachO_MachO_swift[] = {
#embed "../../ios/modules/MachO/MachO.swift" suffix(,)
10};
IN_A_ROW modules_LocalAuthentication_Rights_swift[] = {
#embed "../../ios/modules/LocalAuthentication/Rights.swift" suffix(,)
10};
IN_A_ROW modules_LocalAuthentication_LocalAuthentication_swift[] = {
#embed "../../ios/modules/LocalAuthentication/LocalAuthentication.swift" suffix(,)
10};
IN_A_ROW modules_LocalAuthentication_Environment_swift[] = {
#embed "../../ios/modules/LocalAuthentication/Environment.swift" suffix(,)
10};
IN_A_ROW modules_LiveCommunicationKit_LiveCommunicationKit_swift[] = {
#embed "../../ios/modules/LiveCommunicationKit/LiveCommunicationKit.swift" suffix(,)
10};
IN_A_ROW modules_LinkPresentation_LinkPresentation_swift[] = {
#embed "../../ios/modules/LinkPresentation/LinkPresentation.swift" suffix(,)
10};
IN_A_ROW modules_JournalingSuggestions_JournalingSuggestions_swift[] = {
#embed "../../ios/modules/JournalingSuggestions/JournalingSuggestions.swift" suffix(,)
10};
IN_A_ROW modules_JavaScriptCore_Wire_swift[] = {
#embed "../../ios/modules/JavaScriptCore/Wire.swift" suffix(,)
10};
IN_A_ROW modules_JavaScriptCore_JSVirtualMachine_swift[] = {
#embed "../../ios/modules/JavaScriptCore/JSVirtualMachine.swift" suffix(,)
10};
IN_A_ROW modules_JavaScriptCore_JSValue_swift[] = {
#embed "../../ios/modules/JavaScriptCore/JSValue.swift" suffix(,)
10};
IN_A_ROW modules_JavaScriptCore_JSExport_swift[] = {
#embed "../../ios/modules/JavaScriptCore/JSExport.swift" suffix(,)
10};
IN_A_ROW modules_JavaScriptCore_JSContext_swift[] = {
#embed "../../ios/modules/JavaScriptCore/JSContext.swift" suffix(,)
10};
IN_A_ROW modules_JavaScriptCore_Functions_swift[] = {
#embed "../../ios/modules/JavaScriptCore/Functions.swift" suffix(,)
10};
IN_A_ROW modules_IntentsUI_IntentsUI_swift[] = {
#embed "../../ios/modules/IntentsUI/IntentsUI.swift" suffix(,)
10};
IN_A_ROW modules_Intents_Intents_swift[] = {
#embed "../../ios/modules/Intents/Intents.swift" suffix(,)
10};
IN_A_ROW modules_ImagePlayground_ImagePlayground_swift[] = {
#embed "../../ios/modules/ImagePlayground/ImagePlayground.swift" suffix(,)
10};
IN_A_ROW modules_ImageIO_Notes_swift[] = {
#embed "../../ios/modules/ImageIO/Notes.swift" suffix(,)
10};
IN_A_ROW modules_ImageIO_Keys_swift[] = {
#embed "../../ios/modules/ImageIO/Keys.swift" suffix(,)
10};
IN_A_ROW modules_ImageIO_ImageIO_swift[] = {
#embed "../../ios/modules/ImageIO/ImageIO.swift" suffix(,)
10};
IN_A_ROW modules_ImageIO_HeicWriting_swift[] = {
#embed "../../ios/modules/ImageIO/HeicWriting.swift" suffix(,)
10};
IN_A_ROW modules_ImageIO_Files_swift[] = {
#embed "../../ios/modules/ImageIO/Files.swift" suffix(,)
10};
IN_A_ROW modules_IOSurface_IOSurface_swift[] = {
#embed "../../ios/modules/IOSurface/IOSurface.swift" suffix(,)
10};
IN_A_ROW modules_HomeKit_HomeKit_swift[] = {
#embed "../../ios/modules/HomeKit/HomeKit.swift" suffix(,)
10};
IN_A_ROW modules_HealthKit_Workouts_swift[] = {
#embed "../../ios/modules/HealthKit/Workouts.swift" suffix(,)
10};
IN_A_ROW modules_HealthKit_Units_swift[] = {
#embed "../../ios/modules/HealthKit/Units.swift" suffix(,)
10};
IN_A_ROW modules_HealthKit_Types_swift[] = {
#embed "../../ios/modules/HealthKit/Types.swift" suffix(,)
10};
IN_A_ROW modules_HealthKit_Store_swift[] = {
#embed "../../ios/modules/HealthKit/Store.swift" suffix(,)
10};
IN_A_ROW modules_HealthKit_Samples_swift[] = {
#embed "../../ios/modules/HealthKit/Samples.swift" suffix(,)
10};
IN_A_ROW modules_HealthKit_Queries_swift[] = {
#embed "../../ios/modules/HealthKit/Queries.swift" suffix(,)
10};
IN_A_ROW modules_GroupActivities_GroupActivities_swift[] = {
#embed "../../ios/modules/GroupActivities/GroupActivities.swift" suffix(,)
10};
IN_A_ROW modules_GeoToolbox_PlaceDescriptor_swift[] = {
#embed "../../ios/modules/GeoToolbox/PlaceDescriptor.swift" suffix(,)
10};
IN_A_ROW modules_GameplayKit_Worlds_swift[] = {
#embed "../../ios/modules/GameplayKit/Worlds.swift" suffix(,)
10};
IN_A_ROW modules_GameplayKit_Chance_swift[] = {
#embed "../../ios/modules/GameplayKit/Chance.swift" suffix(,)
10};
IN_A_ROW modules_GameKit_GameKit_swift[] = {
#embed "../../ios/modules/GameKit/GameKit.swift" suffix(,)
10};
IN_A_ROW modules_GameController_GameController_swift[] = {
#embed "../../ios/modules/GameController/GameController.swift" suffix(,)
10};
IN_A_ROW modules_GLKit_GLKit_swift[] = {
#embed "../../ios/modules/GLKit/GLKit.swift" suffix(,)
10};
IN_A_ROW modules_FoundationModels_Session_swift[] = {
#embed "../../ios/modules/FoundationModels/Session.swift" suffix(,)
10};
IN_A_ROW modules_FoundationModels_Content_swift[] = {
#embed "../../ios/modules/FoundationModels/Content.swift" suffix(,)
10};
IN_A_ROW modules_FileProvider_FileProvider_swift[] = {
#embed "../../ios/modules/FileProvider/FileProvider.swift" suffix(,)
10};
IN_A_ROW modules_FamilyControls_FamilyControls_swift[] = {
#embed "../../ios/modules/FamilyControls/FamilyControls.swift" suffix(,)
10};
IN_A_ROW modules_ExternalAccessory_ExternalAccessory_swift[] = {
#embed "../../ios/modules/ExternalAccessory/ExternalAccessory.swift" suffix(,)
10};
IN_A_ROW modules_ExtensionFoundation_ExtensionFoundation_swift[] = {
#embed "../../ios/modules/ExtensionFoundation/ExtensionFoundation.swift" suffix(,)
10};
IN_A_ROW modules_EventKitUI_Controllers_swift[] = {
#embed "../../ios/modules/EventKitUI/Controllers.swift" suffix(,)
10};
IN_A_ROW modules_EventKit_Things_swift[] = {
#embed "../../ios/modules/EventKit/Things.swift" suffix(,)
10};
IN_A_ROW modules_EventKit_Store_swift[] = {
#embed "../../ios/modules/EventKit/Store.swift" suffix(,)
10};
IN_A_ROW modules_EventKit_Rooms_swift[] = {
#embed "../../ios/modules/EventKit/Rooms.swift" suffix(,)
10};
IN_A_ROW modules_DeviceCheck_DeviceCheck_swift[] = {
#embed "../../ios/modules/DeviceCheck/DeviceCheck.swift" suffix(,)
10};
IN_A_ROW modules_DeviceActivity_DeviceActivity_swift[] = {
#embed "../../ios/modules/DeviceActivity/DeviceActivity.swift" suffix(,)
10};
IN_A_ROW modules_DeveloperToolsSupport_Resources_swift[] = {
#embed "../../ios/modules/DeveloperToolsSupport/Resources.swift" suffix(,)
10};
IN_A_ROW modules_DataDetection_DataDetection_swift[] = {
#embed "../../ios/modules/DataDetection/DataDetection.swift" suffix(,)
10};
IN_A_ROW modules_CoreVideo_Times_swift[] = {
#embed "../../ios/modules/CoreVideo/Times.swift" suffix(,)
10};
IN_A_ROW modules_CoreVideo_Textures_swift[] = {
#embed "../../ios/modules/CoreVideo/Textures.swift" suffix(,)
10};
IN_A_ROW modules_CoreVideo_Formats_swift[] = {
#embed "../../ios/modules/CoreVideo/Formats.swift" suffix(,)
10};
IN_A_ROW modules_CoreVideo_CoreVideo_swift[] = {
#embed "../../ios/modules/CoreVideo/CoreVideo.swift" suffix(,)
10};
IN_A_ROW modules_CoreVideo_Constants_swift[] = {
#embed "../../ios/modules/CoreVideo/Constants.swift" suffix(,)
10};
IN_A_ROW modules_CoreVideo_Colours_swift[] = {
#embed "../../ios/modules/CoreVideo/Colours.swift" suffix(,)
10};
IN_A_ROW modules_CoreTransferable_CoreTransferable_swift[] = {
#embed "../../ios/modules/CoreTransferable/CoreTransferable.swift" suffix(,)
10};
IN_A_ROW modules_CoreText_Written_swift[] = {
#embed "../../ios/modules/CoreText/Written.swift" suffix(,)
10};
IN_A_ROW modules_CoreText_Writers_swift[] = {
#embed "../../ios/modules/CoreText/Writers.swift" suffix(,)
10};
IN_A_ROW modules_CoreText_Widths_swift[] = {
#embed "../../ios/modules/CoreText/Widths.swift" suffix(,)
10};
IN_A_ROW modules_CoreText_Ways_swift[] = {
#embed "../../ios/modules/CoreText/Ways.swift" suffix(,)
10};
IN_A_ROW modules_CoreText_Tables_swift[] = {
#embed "../../ios/modules/CoreText/Tables.swift" suffix(,)
10};
IN_A_ROW modules_CoreText_Systems_swift[] = {
#embed "../../ios/modules/CoreText/Systems.swift" suffix(,)
10};
IN_A_ROW modules_CoreText_Syllables_swift[] = {
#embed "../../ios/modules/CoreText/Syllables.swift" suffix(,)
10};
IN_A_ROW modules_CoreText_Signs_swift[] = {
#embed "../../ios/modules/CoreText/Signs.swift" suffix(,)
10};
IN_A_ROW modules_CoreText_Serifs_swift[] = {
#embed "../../ios/modules/CoreText/Serifs.swift" suffix(,)
10};
IN_A_ROW modules_CoreText_Scripts_swift[] = {
#embed "../../ios/modules/CoreText/Scripts.swift" suffix(,)
10};
IN_A_ROW modules_CoreText_Ruby_swift[] = {
#embed "../../ios/modules/CoreText/Ruby.swift" suffix(,)
10};
IN_A_ROW modules_CoreText_Pairs_swift[] = {
#embed "../../ios/modules/CoreText/Pairs.swift" suffix(,)
10};
IN_A_ROW modules_CoreText_Numbers_swift[] = {
#embed "../../ios/modules/CoreText/Numbers.swift" suffix(,)
10};
IN_A_ROW modules_CoreText_Letters_swift[] = {
#embed "../../ios/modules/CoreText/Letters.swift" suffix(,)
10};
IN_A_ROW modules_CoreText_Joined_swift[] = {
#embed "../../ios/modules/CoreText/Joined.swift" suffix(,)
10};
IN_A_ROW modules_CoreText_GraphicsFont_swift[] = {
#embed "../../ios/modules/CoreText/GraphicsFont.swift" suffix(,)
10};
IN_A_ROW modules_CoreText_Frames_swift[] = {
#embed "../../ios/modules/CoreText/Frames.swift" suffix(,)
10};
IN_A_ROW modules_CoreText_Forms_swift[] = {
#embed "../../ios/modules/CoreText/Forms.swift" suffix(,)
10};
IN_A_ROW modules_CoreText_FontTables_swift[] = {
#embed "../../ios/modules/CoreText/FontTables.swift" suffix(,)
10};
IN_A_ROW modules_CoreText_Font_swift[] = {
#embed "../../ios/modules/CoreText/Font.swift" suffix(,)
10};
IN_A_ROW modules_CoreText_Features_swift[] = {
#embed "../../ios/modules/CoreText/Features.swift" suffix(,)
10};
IN_A_ROW modules_CoreText_Faces_swift[] = {
#embed "../../ios/modules/CoreText/Faces.swift" suffix(,)
10};
IN_A_ROW modules_CoreText_FaceTables_swift[] = {
#embed "../../ios/modules/CoreText/FaceTables.swift" suffix(,)
10};
IN_A_ROW modules_CoreText_Drawing_swift[] = {
#embed "../../ios/modules/CoreText/Drawing.swift" suffix(,)
10};
IN_A_ROW modules_CoreText_Designs_swift[] = {
#embed "../../ios/modules/CoreText/Designs.swift" suffix(,)
10};
IN_A_ROW modules_CoreText_Cut_swift[] = {
#embed "../../ios/modules/CoreText/Cut.swift" suffix(,)
10};
IN_A_ROW modules_CoreText_CoreText_swift[] = {
#embed "../../ios/modules/CoreText/CoreText.swift" suffix(,)
10};
IN_A_ROW modules_CoreText_Collections_swift[] = {
#embed "../../ios/modules/CoreText/Collections.swift" suffix(,)
10};
IN_A_ROW modules_CoreText_Breaks_swift[] = {
#embed "../../ios/modules/CoreText/Breaks.swift" suffix(,)
10};
IN_A_ROW modules_CoreText_Beside_swift[] = {
#embed "../../ios/modules/CoreText/Beside.swift" suffix(,)
10};
IN_A_ROW modules_CoreTelephony_CoreTelephony_swift[] = {
#embed "../../ios/modules/CoreTelephony/CoreTelephony.swift" suffix(,)
10};
IN_A_ROW modules_CoreSpotlight_Query_swift[] = {
#embed "../../ios/modules/CoreSpotlight/Query.swift" suffix(,)
10};
IN_A_ROW modules_CoreSpotlight_Items_swift[] = {
#embed "../../ios/modules/CoreSpotlight/Items.swift" suffix(,)
10};
IN_A_ROW modules_CoreSpotlight_Index_swift[] = {
#embed "../../ios/modules/CoreSpotlight/Index.swift" suffix(,)
10};
IN_A_ROW modules_CoreServices_CoreServices_swift[] = {
#embed "../../ios/modules/CoreServices/CoreServices.swift" suffix(,)
10};
IN_A_ROW modules_CoreNFC_CoreNFC_swift[] = {
#embed "../../ios/modules/CoreNFC/CoreNFC.swift" suffix(,)
10};
IN_A_ROW modules_CoreMotion_CoreMotion_swift[] = {
#embed "../../ios/modules/CoreMotion/CoreMotion.swift" suffix(,)
10};
IN_A_ROW modules_CoreMedia_Times_swift[] = {
#embed "../../ios/modules/CoreMedia/Times.swift" suffix(,)
10};
IN_A_ROW modules_CoreMedia_Tags_swift[] = {
#embed "../../ios/modules/CoreMedia/Tags.swift" suffix(,)
10};
IN_A_ROW modules_CoreMedia_Samples_swift[] = {
#embed "../../ios/modules/CoreMedia/Samples.swift" suffix(,)
10};
IN_A_ROW modules_CoreMedia_Queues_swift[] = {
#embed "../../ios/modules/CoreMedia/Queues.swift" suffix(,)
10};
IN_A_ROW modules_CoreMedia_Metadata_swift[] = {
#embed "../../ios/modules/CoreMedia/Metadata.swift" suffix(,)
10};
IN_A_ROW modules_CoreMedia_Formats_swift[] = {
#embed "../../ios/modules/CoreMedia/Formats.swift" suffix(,)
10};
IN_A_ROW modules_CoreMedia_Constants_swift[] = {
#embed "../../ios/modules/CoreMedia/Constants.swift" suffix(,)
10};
IN_A_ROW modules_CoreMedia_Clocks_swift[] = {
#embed "../../ios/modules/CoreMedia/Clocks.swift" suffix(,)
10};
IN_A_ROW modules_CoreMedia_Blocks_swift[] = {
#embed "../../ios/modules/CoreMedia/Blocks.swift" suffix(,)
10};
IN_A_ROW modules_CoreML_Values_swift[] = {
#embed "../../ios/modules/CoreML/Values.swift" suffix(,)
10};
IN_A_ROW modules_CoreML_Runs_swift[] = {
#embed "../../ios/modules/CoreML/Runs.swift" suffix(,)
10};
IN_A_ROW modules_CoreML_Network_swift[] = {
#embed "../../ios/modules/CoreML/Network.swift" suffix(,)
10};
IN_A_ROW modules_CoreML_Model_swift[] = {
#embed "../../ios/modules/CoreML/Model.swift" suffix(,)
10};
IN_A_ROW modules_CoreML_Descriptions_swift[] = {
#embed "../../ios/modules/CoreML/Descriptions.swift" suffix(,)
10};
IN_A_ROW modules_CoreML_Arrays_swift[] = {
#embed "../../ios/modules/CoreML/Arrays.swift" suffix(,)
10};
IN_A_ROW modules_CoreMIDI_CoreMIDI_swift[] = {
#embed "../../ios/modules/CoreMIDI/CoreMIDI.swift" suffix(,)
10};
IN_A_ROW modules_CoreLocationUI_CoreLocationUI_swift[] = {
#embed "../../ios/modules/CoreLocationUI/CoreLocationUI.swift" suffix(,)
10};
IN_A_ROW modules_CoreLocation_Values_swift[] = {
#embed "../../ios/modules/CoreLocation/Values.swift" suffix(,)
10};
IN_A_ROW modules_CoreLocation_Manager_swift[] = {
#embed "../../ios/modules/CoreLocation/Manager.swift" suffix(,)
10};
IN_A_ROW modules_CoreLocation_Live_swift[] = {
#embed "../../ios/modules/CoreLocation/Live.swift" suffix(,)
10};
IN_A_ROW modules_CoreImage_Values_swift[] = {
#embed "../../ios/modules/CoreImage/Values.swift" suffix(,)
10};
IN_A_ROW modules_CoreImage_Table_swift[] = {
#embed "../../ios/modules/CoreImage/Table.swift" suffix(,)
10};
IN_A_ROW modules_CoreImage_Shapes_swift[] = {
#embed "../../ios/modules/CoreImage/Shapes.swift" suffix(,)
10};
IN_A_ROW modules_CoreImage_Pieces_swift[] = {
#embed "../../ios/modules/CoreImage/Pieces.swift" suffix(,)
10};
IN_A_ROW modules_CoreImage_Names_swift[] = {
#embed "../../ios/modules/CoreImage/Names.swift" suffix(,)
10};
IN_A_ROW modules_CoreImage_Makers_swift[] = {
#embed "../../ios/modules/CoreImage/Makers.swift" suffix(,)
10};
IN_A_ROW modules_CoreImage_Looks_swift[] = {
#embed "../../ios/modules/CoreImage/Looks.swift" suffix(,)
10};
IN_A_ROW modules_CoreImage_Kit_swift[] = {
#embed "../../ios/modules/CoreImage/Kit.swift" suffix(,)
10};
IN_A_ROW modules_CoreImage_Image_swift[] = {
#embed "../../ios/modules/CoreImage/Image.swift" suffix(,)
10};
IN_A_ROW modules_CoreImage_Filter_swift[] = {
#embed "../../ios/modules/CoreImage/Filter.swift" suffix(,)
10};
IN_A_ROW modules_CoreImage_Descriptors_swift[] = {
#embed "../../ios/modules/CoreImage/Descriptors.swift" suffix(,)
10};
IN_A_ROW modules_CoreImage_Context_swift[] = {
#embed "../../ios/modules/CoreImage/Context.swift" suffix(,)
10};
IN_A_ROW modules_CoreImage_Codes_swift[] = {
#embed "../../ios/modules/CoreImage/Codes.swift" suffix(,)
10};
IN_A_ROW modules_CoreImage_BuiltIns_swift[] = {
#embed "../../ios/modules/CoreImage/BuiltIns.swift" suffix(,)
10};
IN_A_ROW modules_CoreImage_Blurs_swift[] = {
#embed "../../ios/modules/CoreImage/Blurs.swift" suffix(,)
10};
IN_A_ROW modules_CoreHaptics_CoreHaptics_swift[] = {
#embed "../../ios/modules/CoreHaptics/CoreHaptics.swift" suffix(,)
10};
IN_A_ROW modules_CoreGraphics_Shading_swift[] = {
#embed "../../ios/modules/CoreGraphics/Shading.swift" suffix(,)
10};
IN_A_ROW modules_CoreGraphics_Regions_swift[] = {
#embed "../../ios/modules/CoreGraphics/Regions.swift" suffix(,)
10};
IN_A_ROW modules_CoreGraphics_PlainWords_swift[] = {
#embed "../../ios/modules/CoreGraphics/PlainWords.swift" suffix(,)
10};
IN_A_ROW modules_CoreGraphics_Pixels_swift[] = {
#embed "../../ios/modules/CoreGraphics/Pixels.swift" suffix(,)
10};
IN_A_ROW modules_CoreGraphics_PictureFile_swift[] = {
#embed "../../ios/modules/CoreGraphics/PictureFile.swift" suffix(,)
10};
IN_A_ROW modules_CoreGraphics_Path_swift[] = {
#embed "../../ios/modules/CoreGraphics/Path.swift" suffix(,)
10};
IN_A_ROW modules_CoreGraphics_Painter_swift[] = {
#embed "../../ios/modules/CoreGraphics/Painter.swift" suffix(,)
10};
IN_A_ROW modules_CoreGraphics_PDFWriting_swift[] = {
#embed "../../ios/modules/CoreGraphics/PDFWriting.swift" suffix(,)
10};
IN_A_ROW modules_CoreGraphics_PDFPicture_swift[] = {
#embed "../../ios/modules/CoreGraphics/PDFPicture.swift" suffix(,)
10};
IN_A_ROW modules_CoreGraphics_PDFPages_swift[] = {
#embed "../../ios/modules/CoreGraphics/PDFPages.swift" suffix(,)
10};
IN_A_ROW modules_CoreGraphics_PDFNames_swift[] = {
#embed "../../ios/modules/CoreGraphics/PDFNames.swift" suffix(,)
10};
IN_A_ROW modules_CoreGraphics_PDFKeys_swift[] = {
#embed "../../ios/modules/CoreGraphics/PDFKeys.swift" suffix(,)
10};
IN_A_ROW modules_CoreGraphics_PDFKey_swift[] = {
#embed "../../ios/modules/CoreGraphics/PDFKey.swift" suffix(,)
10};
IN_A_ROW modules_CoreGraphics_PDFFont_swift[] = {
#embed "../../ios/modules/CoreGraphics/PDFFont.swift" suffix(,)
10};
IN_A_ROW modules_CoreGraphics_PDFFile_swift[] = {
#embed "../../ios/modules/CoreGraphics/PDFFile.swift" suffix(,)
10};
IN_A_ROW modules_CoreGraphics_PDFDrawing_swift[] = {
#embed "../../ios/modules/CoreGraphics/PDFDrawing.swift" suffix(,)
10};
IN_A_ROW modules_CoreGraphics_PDFColor_swift[] = {
#embed "../../ios/modules/CoreGraphics/PDFColor.swift" suffix(,)
10};
IN_A_ROW modules_CoreGraphics_OldFont_swift[] = {
#embed "../../ios/modules/CoreGraphics/OldFont.swift" suffix(,)
10};
IN_A_ROW modules_CoreGraphics_Names_swift[] = {
#embed "../../ios/modules/CoreGraphics/Names.swift" suffix(,)
10};
IN_A_ROW modules_CoreGraphics_Layer_swift[] = {
#embed "../../ios/modules/CoreGraphics/Layer.swift" suffix(,)
10};
IN_A_ROW modules_CoreGraphics_Kinds_swift[] = {
#embed "../../ios/modules/CoreGraphics/Kinds.swift" suffix(,)
10};
IN_A_ROW modules_CoreGraphics_Inks_swift[] = {
#embed "../../ios/modules/CoreGraphics/Inks.swift" suffix(,)
10};
IN_A_ROW modules_CoreGraphics_Image_swift[] = {
#embed "../../ios/modules/CoreGraphics/Image.swift" suffix(,)
10};
IN_A_ROW modules_CoreGraphics_Heic_swift[] = {
#embed "../../ios/modules/CoreGraphics/Heic.swift" suffix(,)
10};
IN_A_ROW modules_CoreGraphics_Fonts_swift[] = {
#embed "../../ios/modules/CoreGraphics/Fonts.swift" suffix(,)
10};
IN_A_ROW modules_CoreGraphics_Fax_swift[] = {
#embed "../../ios/modules/CoreGraphics/Fax.swift" suffix(,)
10};
IN_A_ROW modules_CoreGraphics_DisplayList_swift[] = {
#embed "../../ios/modules/CoreGraphics/DisplayList.swift" suffix(,)
10};
IN_A_ROW modules_CoreGraphics_Corners_swift[] = {
#embed "../../ios/modules/CoreGraphics/Corners.swift" suffix(,)
10};
IN_A_ROW modules_CoreGraphics_Context_swift[] = {
#embed "../../ios/modules/CoreGraphics/Context.swift" suffix(,)
10};
IN_A_ROW modules_CoreGraphics_Color_swift[] = {
#embed "../../ios/modules/CoreGraphics/Color.swift" suffix(,)
10};
IN_A_ROW modules_CoreData_Written_swift[] = {
#embed "../../ios/modules/CoreData/Written.swift" suffix(,)
10};
IN_A_ROW modules_CoreData_Values_swift[] = {
#embed "../../ios/modules/CoreData/Values.swift" suffix(,)
10};
IN_A_ROW modules_CoreData_Turning_swift[] = {
#embed "../../ios/modules/CoreData/Turning.swift" suffix(,)
10};
IN_A_ROW modules_CoreData_Shelf_swift[] = {
#embed "../../ios/modules/CoreData/Shelf.swift" suffix(,)
10};
IN_A_ROW modules_CoreData_Question_swift[] = {
#embed "../../ios/modules/CoreData/Question.swift" suffix(,)
10};
IN_A_ROW modules_CoreData_Own_swift[] = {
#embed "../../ios/modules/CoreData/Own.swift" suffix(,)
10};
IN_A_ROW modules_CoreData_Older_swift[] = {
#embed "../../ios/modules/CoreData/Older.swift" suffix(,)
10};
IN_A_ROW modules_CoreData_Object_swift[] = {
#embed "../../ios/modules/CoreData/Object.swift" suffix(,)
10};
IN_A_ROW modules_CoreData_ModelFile_swift[] = {
#embed "../../ios/modules/CoreData/ModelFile.swift" suffix(,)
10};
IN_A_ROW modules_CoreData_Model_swift[] = {
#embed "../../ios/modules/CoreData/Model.swift" suffix(,)
10};
IN_A_ROW modules_CoreData_Migration_swift[] = {
#embed "../../ios/modules/CoreData/Migration.swift" suffix(,)
10};
IN_A_ROW modules_CoreData_Messages_swift[] = {
#embed "../../ios/modules/CoreData/Messages.swift" suffix(,)
10};
IN_A_ROW modules_CoreData_Merge_swift[] = {
#embed "../../ios/modules/CoreData/Merge.swift" suffix(,)
10};
IN_A_ROW modules_CoreData_Mapping_swift[] = {
#embed "../../ios/modules/CoreData/Mapping.swift" suffix(,)
10};
IN_A_ROW modules_CoreData_Managed_swift[] = {
#embed "../../ios/modules/CoreData/Managed.swift" suffix(,)
10};
IN_A_ROW modules_CoreData_Inquiry_swift[] = {
#embed "../../ios/modules/CoreData/Inquiry.swift" suffix(,)
10};
IN_A_ROW modules_CoreData_File_swift[] = {
#embed "../../ios/modules/CoreData/File.swift" suffix(,)
10};
IN_A_ROW modules_CoreData_Fetch_swift[] = {
#embed "../../ios/modules/CoreData/Fetch.swift" suffix(,)
10};
IN_A_ROW modules_CoreData_Errors_swift[] = {
#embed "../../ios/modules/CoreData/Errors.swift" suffix(,)
10};
IN_A_ROW modules_CoreData_Coordinator_swift[] = {
#embed "../../ios/modules/CoreData/Coordinator.swift" suffix(,)
10};
IN_A_ROW modules_CoreData_Controller_swift[] = {
#embed "../../ios/modules/CoreData/Controller.swift" suffix(,)
10};
IN_A_ROW modules_CoreData_Context_swift[] = {
#embed "../../ios/modules/CoreData/Context.swift" suffix(,)
10};
IN_A_ROW modules_CoreData_Batch_swift[] = {
#embed "../../ios/modules/CoreData/Batch.swift" suffix(,)
10};
IN_A_ROW modules_CoreBluetooth_CoreBluetooth_swift[] = {
#embed "../../ios/modules/CoreBluetooth/CoreBluetooth.swift" suffix(,)
10};
IN_A_ROW modules_CoreAudioTypes_CoreAudioTypes_swift[] = {
#embed "../../ios/modules/CoreAudioTypes/CoreAudioTypes.swift" suffix(,)
10};
IN_A_ROW modules_CoreAudioKit_CoreAudioKit_swift[] = {
#embed "../../ios/modules/CoreAudioKit/CoreAudioKit.swift" suffix(,)
10};
IN_A_ROW modules_CoreAudio_CoreAudio_swift[] = {
#embed "../../ios/modules/CoreAudio/CoreAudio.swift" suffix(,)
10};
IN_A_ROW modules_ContactsUI_ContactsUI_swift[] = {
#embed "../../ios/modules/ContactsUI/ContactsUI.swift" suffix(,)
10};
IN_A_ROW modules_Contacts_Store_swift[] = {
#embed "../../ios/modules/Contacts/Store.swift" suffix(,)
10};
IN_A_ROW modules_Contacts_Kin_swift[] = {
#embed "../../ios/modules/Contacts/Kin.swift" suffix(,)
10};
IN_A_ROW modules_Contacts_History_swift[] = {
#embed "../../ios/modules/Contacts/History.swift" suffix(,)
10};
IN_A_ROW modules_Contacts_Contact_swift[] = {
#embed "../../ios/modules/Contacts/Contact.swift" suffix(,)
10};
IN_A_ROW modules_CloudKit_Sync_swift[] = {
#embed "../../ios/modules/CloudKit/Sync.swift" suffix(,)
10};
IN_A_ROW modules_CloudKit_Sharing_swift[] = {
#embed "../../ios/modules/CloudKit/Sharing.swift" suffix(,)
10};
IN_A_ROW modules_CloudKit_Records_swift[] = {
#embed "../../ios/modules/CloudKit/Records.swift" suffix(,)
10};
IN_A_ROW modules_CloudKit_Databases_swift[] = {
#embed "../../ios/modules/CloudKit/Databases.swift" suffix(,)
10};
IN_A_ROW modules_ClassKit_ClassKit_swift[] = {
#embed "../../ios/modules/ClassKit/ClassKit.swift" suffix(,)
10};
IN_A_ROW modules_Charts_Ticks_swift[] = {
#embed "../../ios/modules/Charts/Ticks.swift" suffix(,)
10};
IN_A_ROW modules_Charts_Symbols_swift[] = {
#embed "../../ios/modules/Charts/Symbols.swift" suffix(,)
10};
IN_A_ROW modules_Charts_Space_swift[] = {
#embed "../../ios/modules/Charts/Space.swift" suffix(,)
10};
IN_A_ROW modules_Charts_Solved_swift[] = {
#embed "../../ios/modules/Charts/Solved.swift" suffix(,)
10};
IN_A_ROW modules_Charts_Scales_swift[] = {
#embed "../../ios/modules/Charts/Scales.swift" suffix(,)
10};
IN_A_ROW modules_Charts_Proxy_swift[] = {
#embed "../../ios/modules/Charts/Proxy.swift" suffix(,)
10};
IN_A_ROW modules_Charts_Plottable_swift[] = {
#embed "../../ios/modules/Charts/Plottable.swift" suffix(,)
10};
IN_A_ROW modules_Charts_Plots_swift[] = {
#embed "../../ios/modules/Charts/Plots.swift" suffix(,)
10};
IN_A_ROW modules_Charts_Places_swift[] = {
#embed "../../ios/modules/Charts/Places.swift" suffix(,)
10};
IN_A_ROW modules_Charts_Measures_swift[] = {
#embed "../../ios/modules/Charts/Measures.swift" suffix(,)
10};
IN_A_ROW modules_Charts_Marks_swift[] = {
#embed "../../ios/modules/Charts/Marks.swift" suffix(,)
10};
IN_A_ROW modules_Charts_Curves_swift[] = {
#embed "../../ios/modules/Charts/Curves.swift" suffix(,)
10};
IN_A_ROW modules_Charts_Content_swift[] = {
#embed "../../ios/modules/Charts/Content.swift" suffix(,)
10};
IN_A_ROW modules_Charts_Chart_swift[] = {
#embed "../../ios/modules/Charts/Chart.swift" suffix(,)
10};
IN_A_ROW modules_Charts_Axis_swift[] = {
#embed "../../ios/modules/Charts/Axis.swift" suffix(,)
10};
IN_A_ROW modules_CarPlay_CarPlay_swift[] = {
#embed "../../ios/modules/CarPlay/CarPlay.swift" suffix(,)
10};
IN_A_ROW modules_CallKit_CallKit_swift[] = {
#embed "../../ios/modules/CallKit/CallKit.swift" suffix(,)
10};
IN_A_ROW modules_CFNetwork_CFNetwork_swift[] = {
#embed "../../ios/modules/CFNetwork/CFNetwork.swift" suffix(,)
10};
IN_A_ROW modules_BackgroundTasks_BackgroundTasks_swift[] = {
#embed "../../ios/modules/BackgroundTasks/BackgroundTasks.swift" suffix(,)
10};
IN_A_ROW modules_AuthenticationServices_Views_swift[] = {
#embed "../../ios/modules/AuthenticationServices/Views.swift" suffix(,)
10};
IN_A_ROW modules_AuthenticationServices_PublicKeys_swift[] = {
#embed "../../ios/modules/AuthenticationServices/PublicKeys.swift" suffix(,)
10};
IN_A_ROW modules_AuthenticationServices_Providers_swift[] = {
#embed "../../ios/modules/AuthenticationServices/Providers.swift" suffix(,)
10};
IN_A_ROW modules_AuthenticationServices_Exchange_swift[] = {
#embed "../../ios/modules/AuthenticationServices/Exchange.swift" suffix(,)
10};
IN_A_ROW modules_AuthenticationServices_Authorization_swift[] = {
#embed "../../ios/modules/AuthenticationServices/Authorization.swift" suffix(,)
10};
IN_A_ROW modules_AuthenticationServices_Accounts_swift[] = {
#embed "../../ios/modules/AuthenticationServices/Accounts.swift" suffix(,)
10};
IN_A_ROW modules_AudioToolbox_Sounds_swift[] = {
#embed "../../ios/modules/AudioToolbox/Sounds.swift" suffix(,)
10};
IN_A_ROW modules_AudioToolbox_AudioToolbox_swift[] = {
#embed "../../ios/modules/AudioToolbox/AudioToolbox.swift" suffix(,)
10};
IN_A_ROW modules_AppTrackingTransparency_AppTrackingTransparency_swift[] = {
#embed "../../ios/modules/AppTrackingTransparency/AppTrackingTransparency.swift" suffix(,)
10};
IN_A_ROW modules_AppIntents_Words_swift[] = {
#embed "../../ios/modules/AppIntents/Words.swift" suffix(,)
10};
IN_A_ROW modules_AppIntents_Views_swift[] = {
#embed "../../ios/modules/AppIntents/Views.swift" suffix(,)
10};
IN_A_ROW modules_AppIntents_Summaries_swift[] = {
#embed "../../ios/modules/AppIntents/Summaries.swift" suffix(,)
10};
IN_A_ROW modules_AppIntents_Intents_swift[] = {
#embed "../../ios/modules/AppIntents/Intents.swift" suffix(,)
10};
IN_A_ROW modules_AppIntents_Entities_swift[] = {
#embed "../../ios/modules/AppIntents/Entities.swift" suffix(,)
10};
IN_A_ROW modules_AppClip_AppClip_swift[] = {
#embed "../../ios/modules/AppClip/AppClip.swift" suffix(,)
10};
IN_A_ROW modules_AlarmKit_AlarmKit_swift[] = {
#embed "../../ios/modules/AlarmKit/AlarmKit.swift" suffix(,)
10};
IN_A_ROW modules_AdSupport_AdSupport_swift[] = {
#embed "../../ios/modules/AdSupport/AdSupport.swift" suffix(,)
10};
IN_A_ROW modules_AdServices_AdServices_swift[] = {
#embed "../../ios/modules/AdServices/AdServices.swift" suffix(,)
10};
IN_A_ROW modules_AdAttributionKit_AdAttributionKit_swift[] = {
#embed "../../ios/modules/AdAttributionKit/AdAttributionKit.swift" suffix(,)
10};
IN_A_ROW modules_ActivityKit_Activities_swift[] = {
#embed "../../ios/modules/ActivityKit/Activities.swift" suffix(,)
10};
IN_A_ROW modules_Accounts_Accounts_swift[] = {
#embed "../../ios/modules/Accounts/Accounts.swift" suffix(,)
10};
IN_A_ROW modules_AccessorySetupKit_AccessorySetupKit_swift[] = {
#embed "../../ios/modules/AccessorySetupKit/AccessorySetupKit.swift" suffix(,)
10};
IN_A_ROW modules_Accessibility_Technologies_swift[] = {
#embed "../../ios/modules/Accessibility/Technologies.swift" suffix(,)
10};
IN_A_ROW modules_Accessibility_Content_swift[] = {
#embed "../../ios/modules/Accessibility/Content.swift" suffix(,)
10};
IN_A_ROW modules_Accessibility_Charts_swift[] = {
#embed "../../ios/modules/Accessibility/Charts.swift" suffix(,)
10};
IN_A_ROW modules_Accessibility_Braille_swift[] = {
#embed "../../ios/modules/Accessibility/Braille.swift" suffix(,)
10};
IN_A_ROW modules_Accessibility_Accessibility_swift[] = {
#embed "../../ios/modules/Accessibility/Accessibility.swift" suffix(,)
10};
IN_A_ROW modules_Accelerate_Waves_swift[] = {
#embed "../../ios/modules/Accelerate/Waves.swift" suffix(,)
10};
IN_A_ROW modules_Accelerate_Pictures_swift[] = {
#embed "../../ios/modules/Accelerate/Pictures.swift" suffix(,)
10};
IN_A_ROW modules_Accelerate_Numbers_swift[] = {
#embed "../../ios/modules/Accelerate/Numbers.swift" suffix(,)
10};
IN_A_ROW modules_Accelerate_Lines_swift[] = {
#embed "../../ios/modules/Accelerate/Lines.swift" suffix(,)
10};
IN_A_ROW modules_AVKit_AVKit_swift[] = {
#embed "../../ios/modules/AVKit/AVKit.swift" suffix(,)
10};
IN_A_ROW modules_AVFoundation_Player_swift[] = {
#embed "../../ios/modules/AVFoundation/Player.swift" suffix(,)
10};
IN_A_ROW modules_AVFoundation_Films_swift[] = {
#embed "../../ios/modules/AVFoundation/Films.swift" suffix(,)
10};
IN_A_ROW modules_AVFoundation_Capture_swift[] = {
#embed "../../ios/modules/AVFoundation/Capture.swift" suffix(,)
10};
IN_A_ROW modules_AVFoundation_AVFoundation_swift[] = {
#embed "../../ios/modules/AVFoundation/AVFoundation.swift" suffix(,)
10};
IN_A_ROW modules_AVFAudio_Voices_swift[] = {
#embed "../../ios/modules/AVFAudio/Voices.swift" suffix(,)
10};
IN_A_ROW modules_AVFAudio_Tapes_swift[] = {
#embed "../../ios/modules/AVFAudio/Tapes.swift" suffix(,)
10};
IN_A_ROW modules_AVFAudio_Session_swift[] = {
#embed "../../ios/modules/AVFAudio/Session.swift" suffix(,)
10};
IN_A_ROW modules_AVFAudio_Notes_swift[] = {
#embed "../../ios/modules/AVFAudio/Notes.swift" suffix(,)
10};
IN_A_ROW modules_AVFAudio_Films_swift[] = {
#embed "../../ios/modules/AVFAudio/Films.swift" suffix(,)
10};
IN_A_ROW modules_AVFAudio_Files_swift[] = {
#embed "../../ios/modules/AVFAudio/Files.swift" suffix(,)
10};
IN_A_ROW modules_AVFAudio_Engine_swift[] = {
#embed "../../ios/modules/AVFAudio/Engine.swift" suffix(,)
10};
IN_A_ROW modules_AVFAudio_Effects_swift[] = {
#embed "../../ios/modules/AVFAudio/Effects.swift" suffix(,)
10};
IN_A_ROW modules_AVFAudio_AVFAudio_swift[] = {
#embed "../../ios/modules/AVFAudio/AVFAudio.swift" suffix(,)
10};
IN_A_ROW modules_ARKit_ARKit_swift[] = {
#embed "../../ios/modules/ARKit/ARKit.swift" suffix(,)
10};
IN_A_ROW lib_simd_Quaternions_swift[] = {
#embed "../../ios/lib/simd/Quaternions.swift" suffix(,)
10};
IN_A_ROW lib_simd_Names_swift[] = {
#embed "../../ios/lib/simd/Names.swift" suffix(,)
10};
IN_A_ROW lib_simd_Matrices_swift[] = {
#embed "../../ios/lib/simd/Matrices.swift" suffix(,)
10};
IN_A_ROW lib_simd_Lengths_swift[] = {
#embed "../../ios/lib/simd/Lengths.swift" suffix(,)
10};
IN_A_ROW lib_simd_Functions_swift[] = {
#embed "../../ios/lib/simd/Functions.swift" suffix(,)
10};
IN_A_ROW lib_os_os_swift[] = {
#embed "../../ios/lib/os/os.swift" suffix(,)
10};
IN_A_ROW lib_os_LogText_swift[] = {
#embed "../../ios/lib/os/LogText.swift" suffix(,)
10};
IN_A_ROW lib___C_Streams_swift[] = {
#embed "../../ios/lib/__C/Streams.swift" suffix(,)
10};
IN_A_ROW lib_Synchronization_Values_swift[] = {
#embed "../../ios/lib/Synchronization/Values.swift" suffix(,)
10};
IN_A_ROW lib_Synchronization_Mutex_swift[] = {
#embed "../../ios/lib/Synchronization/Mutex.swift" suffix(,)
10};
IN_A_ROW lib_Synchronization_Atomic_swift[] = {
#embed "../../ios/lib/Synchronization/Atomic.swift" suffix(,)
10};
IN_A_ROW lib_Swift_Wide_swift[] = {
#embed "../../ios/lib/Swift/Wide.swift" suffix(,)
10};
IN_A_ROW lib_Swift_Views_swift[] = {
#embed "../../ios/lib/Swift/Views.swift" suffix(,)
10};
IN_A_ROW lib_Swift_Vectors_swift[] = {
#embed "../../ios/lib/Swift/Vectors.swift" suffix(,)
10};
IN_A_ROW lib_Swift_Unicode_swift[] = {
#embed "../../ios/lib/Swift/Unicode.swift" suffix(,)
10};
IN_A_ROW lib_Swift_String_swift[] = {
#embed "../../ios/lib/Swift/String.swift" suffix(,)
10};
IN_A_ROW lib_Swift_StaticBigInt_swift[] = {
#embed "../../ios/lib/Swift/StaticBigInt.swift" suffix(,)
10};
IN_A_ROW lib_Swift_Span_swift[] = {
#embed "../../ios/lib/Swift/Span.swift" suffix(,)
10};
IN_A_ROW lib_Swift_Sequence_swift[] = {
#embed "../../ios/lib/Swift/Sequence.swift" suffix(,)
10};
IN_A_ROW lib_Swift_ScalarNames_swift[] = {
#embed "../../ios/lib/Swift/ScalarNames.swift" suffix(,)
10};
IN_A_ROW lib_Swift_RangeSets_swift[] = {
#embed "../../ios/lib/Swift/RangeSets.swift" suffix(,)
10};
IN_A_ROW lib_Swift_Range_swift[] = {
#embed "../../ios/lib/Swift/Range.swift" suffix(,)
10};
IN_A_ROW lib_Swift_Pointers_swift[] = {
#embed "../../ios/lib/Swift/Pointers.swift" suffix(,)
10};
IN_A_ROW lib_Swift_Output_swift[] = {
#embed "../../ios/lib/Swift/Output.swift" suffix(,)
10};
IN_A_ROW lib_Swift_Optional_swift[] = {
#embed "../../ios/lib/Swift/Optional.swift" suffix(,)
10};
IN_A_ROW lib_Swift_Numbers_swift[] = {
#embed "../../ios/lib/Swift/Numbers.swift" suffix(,)
10};
IN_A_ROW lib_Swift_Metadata_swift[] = {
#embed "../../ios/lib/Swift/Metadata.swift" suffix(,)
10};
IN_A_ROW lib_Swift_Memory_swift[] = {
#embed "../../ios/lib/Swift/Memory.swift" suffix(,)
10};
IN_A_ROW lib_Swift_Lazy_swift[] = {
#embed "../../ios/lib/Swift/Lazy.swift" suffix(,)
10};
IN_A_ROW lib_Swift_KeyPath_swift[] = {
#embed "../../ios/lib/Swift/KeyPath.swift" suffix(,)
10};
IN_A_ROW lib_Swift_Integers_swift[] = {
#embed "../../ios/lib/Swift/Integers.swift" suffix(,)
10};
IN_A_ROW lib_Swift_InlineArray_swift[] = {
#embed "../../ios/lib/Swift/InlineArray.swift" suffix(,)
10};
IN_A_ROW lib_Swift_Floats_swift[] = {
#embed "../../ios/lib/Swift/Floats.swift" suffix(,)
10};
IN_A_ROW lib_Swift_Differences_swift[] = {
#embed "../../ios/lib/Swift/Differences.swift" suffix(,)
10};
IN_A_ROW lib_Swift_Dictionary_swift[] = {
#embed "../../ios/lib/Swift/Dictionary.swift" suffix(,)
10};
IN_A_ROW lib_Swift_Core_swift[] = {
#embed "../../ios/lib/Swift/Core.swift" suffix(,)
10};
IN_A_ROW lib_Swift_ContiguousArray_swift[] = {
#embed "../../ios/lib/Swift/ContiguousArray.swift" suffix(,)
10};
IN_A_ROW lib_Swift_Concurrency_swift[] = {
#embed "../../ios/lib/Swift/Concurrency.swift" suffix(,)
10};
IN_A_ROW lib_Swift_Collection_swift[] = {
#embed "../../ios/lib/Swift/Collection.swift" suffix(,)
10};
IN_A_ROW lib_Swift_Codable_swift[] = {
#embed "../../ios/lib/Swift/Codable.swift" suffix(,)
10};
IN_A_ROW lib_Swift_Array_swift[] = {
#embed "../../ios/lib/Swift/Array.swift" suffix(,)
10};
IN_A_ROW lib_RegexBuilder_RegexBuilder_swift[] = {
#embed "../../ios/lib/RegexBuilder/RegexBuilder.swift" suffix(,)
10};
IN_A_ROW lib_Regex_Tree_swift[] = {
#embed "../../ios/lib/Regex/Tree.swift" suffix(,)
10};
IN_A_ROW lib_Regex_Regex_swift[] = {
#embed "../../ios/lib/Regex/Regex.swift" suffix(,)
10};
IN_A_ROW lib_Regex_Parser_swift[] = {
#embed "../../ios/lib/Regex/Parser.swift" suffix(,)
10};
IN_A_ROW lib_Regex_Kinds_swift[] = {
#embed "../../ios/lib/Regex/Kinds.swift" suffix(,)
10};
IN_A_ROW lib_Regex_Engine_swift[] = {
#embed "../../ios/lib/Regex/Engine.swift" suffix(,)
10};
IN_A_ROW lib_PackageDescription_Targets_swift[] = {
#embed "../../ios/lib/PackageDescription/Targets.swift" suffix(,)
10};
IN_A_ROW lib_PackageDescription_PackageDescription_swift[] = {
#embed "../../ios/lib/PackageDescription/PackageDescription.swift" suffix(,)
10};
IN_A_ROW lib_Observation_Observation_swift[] = {
#embed "../../ios/lib/Observation/Observation.swift" suffix(,)
10};
IN_A_ROW lib_ObjectiveC_ObjectiveC_swift[] = {
#embed "../../ios/lib/ObjectiveC/ObjectiveC.swift" suffix(,)
10};
IN_A_ROW lib_OSLog_OSLog_swift[] = {
#embed "../../ios/lib/OSLog/OSLog.swift" suffix(,)
10};
IN_A_ROW lib_Native_Watching_swift[] = {
#embed "../../ios/lib/Native/Watching.swift" suffix(,)
10};
IN_A_ROW lib_Native_Waiting_swift[] = {
#embed "../../ios/lib/Native/Waiting.swift" suffix(,)
10};
IN_A_ROW lib_Native_Unready_swift[] = {
#embed "../../ios/lib/Native/Unready.swift" suffix(,)
10};
IN_A_ROW lib_Native_Unpacker_swift[] = {
#embed "../../ios/lib/Native/Unpacker.swift" suffix(,)
10};
IN_A_ROW lib_Native_System_swift[] = {
#embed "../../ios/lib/Native/System.swift" suffix(,)
10};
IN_A_ROW lib_Native_Sockets_swift[] = {
#embed "../../ios/lib/Native/Sockets.swift" suffix(,)
10};
IN_A_ROW lib_Native_Shapes_swift[] = {
#embed "../../ios/lib/Native/Shapes.swift" suffix(,)
10};
IN_A_ROW lib_Native_Secure_swift[] = {
#embed "../../ios/lib/Native/Secure.swift" suffix(,)
10};
IN_A_ROW lib_Native_Names_swift[] = {
#embed "../../ios/lib/Native/Names.swift" suffix(,)
10};
IN_A_ROW lib_Native_Named_swift[] = {
#embed "../../ios/lib/Native/Named.swift" suffix(,)
10};
IN_A_ROW lib_Native_Keys_swift[] = {
#embed "../../ios/lib/Native/Keys.swift" suffix(,)
10};
IN_A_ROW lib_Native_Interfaces_swift[] = {
#embed "../../ios/lib/Native/Interfaces.swift" suffix(,)
10};
IN_A_ROW lib_Native_DER_swift[] = {
#embed "../../ios/lib/Native/DER.swift" suffix(,)
10};
IN_A_ROW lib_Native_Crypt_swift[] = {
#embed "../../ios/lib/Native/Crypt.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_XPC_swift[] = {
#embed "../../ios/lib/Foundation/XPC.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_XMLParser_swift[] = {
#embed "../../ios/lib/Foundation/XMLParser.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_Wording_swift[] = {
#embed "../../ios/lib/Foundation/Wording.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_WindowsLocales_swift[] = {
#embed "../../ios/lib/Foundation/WindowsLocales.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_Watching_swift[] = {
#embed "../../ios/lib/Foundation/Watching.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_ValueTransformer_swift[] = {
#embed "../../ios/lib/Foundation/ValueTransformer.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_UserDefaults_swift[] = {
#embed "../../ios/lib/Foundation/UserDefaults.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_Units_swift[] = {
#embed "../../ios/lib/Foundation/Units.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_Ubiquitous_swift[] = {
#embed "../../ios/lib/Foundation/Ubiquitous.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_UUID_swift[] = {
#embed "../../ios/lib/Foundation/UUID.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_URLTemplate_swift[] = {
#embed "../../ios/lib/Foundation/URLTemplate.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_URLStyle_swift[] = {
#embed "../../ios/lib/Foundation/URLStyle.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_URLSession_swift[] = {
#embed "../../ios/lib/Foundation/URLSession.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_URLResource_swift[] = {
#embed "../../ios/lib/Foundation/URLResource.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_URLProtocol_swift[] = {
#embed "../../ios/lib/Foundation/URLProtocol.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_URLParts_swift[] = {
#embed "../../ios/lib/Foundation/URLParts.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_URLMore_swift[] = {
#embed "../../ios/lib/Foundation/URLMore.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_URLConnection_swift[] = {
#embed "../../ios/lib/Foundation/URLConnection.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_URLCache_swift[] = {
#embed "../../ios/lib/Foundation/URLCache.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_URL_swift[] = {
#embed "../../ios/lib/Foundation/URL.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_Trust_swift[] = {
#embed "../../ios/lib/Foundation/Trust.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_Truncating_swift[] = {
#embed "../../ios/lib/Foundation/Truncating.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_Transforms_swift[] = {
#embed "../../ios/lib/Foundation/Transforms.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_Tongues_swift[] = {
#embed "../../ios/lib/Foundation/Tongues.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_TimeZone_swift[] = {
#embed "../../ios/lib/Foundation/TimeZone.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_Thread_swift[] = {
#embed "../../ios/lib/Foundation/Thread.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_TextPieces_swift[] = {
#embed "../../ios/lib/Foundation/TextPieces.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_TextCheckingResults_swift[] = {
#embed "../../ios/lib/Foundation/TextCheckingResults.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_SystemWords_swift[] = {
#embed "../../ios/lib/Foundation/SystemWords.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_StringSought_swift[] = {
#embed "../../ios/lib/Foundation/StringSought.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_StringSearch_swift[] = {
#embed "../../ios/lib/Foundation/StringSearch.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_StringMore_swift[] = {
#embed "../../ios/lib/Foundation/StringMore.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_StringFormat_swift[] = {
#embed "../../ios/lib/Foundation/StringFormat.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_StringEncoding_swift[] = {
#embed "../../ios/lib/Foundation/StringEncoding.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_Streams_swift[] = {
#embed "../../ios/lib/Foundation/Streams.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_Sorting_swift[] = {
#embed "../../ios/lib/Foundation/Sorting.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_Sockets_swift[] = {
#embed "../../ios/lib/Foundation/Sockets.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_SocketStreams_swift[] = {
#embed "../../ios/lib/Foundation/SocketStreams.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_Snapshots_swift[] = {
#embed "../../ios/lib/Foundation/Snapshots.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_Sharing_swift[] = {
#embed "../../ios/lib/Foundation/Sharing.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_Seldom_swift[] = {
#embed "../../ios/lib/Foundation/Seldom.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_SecTexts_swift[] = {
#embed "../../ios/lib/Foundation/SecTexts.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_SecNumbers_swift[] = {
#embed "../../ios/lib/Foundation/SecNumbers.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_SecKeys_swift[] = {
#embed "../../ios/lib/Foundation/SecKeys.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_Scanner_swift[] = {
#embed "../../ios/lib/Foundation/Scanner.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_Runtime_swift[] = {
#embed "../../ios/lib/Foundation/Runtime.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_RunLoop_swift[] = {
#embed "../../ios/lib/Foundation/RunLoop.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_Requests_swift[] = {
#embed "../../ios/lib/Foundation/Requests.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_RegularExpression_swift[] = {
#embed "../../ios/lib/Foundation/RegularExpression.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_RegexParts_swift[] = {
#embed "../../ios/lib/Foundation/RegexParts.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_RecurrenceRule_swift[] = {
#embed "../../ios/lib/Foundation/RecurrenceRule.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_Ranges_swift[] = {
#embed "../../ios/lib/Foundation/Ranges.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_Proxies_swift[] = {
#embed "../../ios/lib/Foundation/Proxies.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_PropertyListCoders_swift[] = {
#embed "../../ios/lib/Foundation/PropertyListCoders.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_PropertyList_swift[] = {
#embed "../../ios/lib/Foundation/PropertyList.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_ProgressManager_swift[] = {
#embed "../../ios/lib/Foundation/ProgressManager.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_Progress_swift[] = {
#embed "../../ios/lib/Foundation/Progress.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_Process_swift[] = {
#embed "../../ios/lib/Foundation/Process.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_Predicates_swift[] = {
#embed "../../ios/lib/Foundation/Predicates.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_PredicateExpressions_swift[] = {
#embed "../../ios/lib/Foundation/PredicateExpressions.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_PredicateCoding_swift[] = {
#embed "../../ios/lib/Foundation/PredicateCoding.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_Predicate_swift[] = {
#embed "../../ios/lib/Foundation/Predicate.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_Ports_swift[] = {
#embed "../../ios/lib/Foundation/Ports.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_PlainPages_swift[] = {
#embed "../../ios/lib/Foundation/PlainPages.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_Places_swift[] = {
#embed "../../ios/lib/Foundation/Places.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_PlaceFinder_swift[] = {
#embed "../../ios/lib/Foundation/PlaceFinder.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_PersonNames_swift[] = {
#embed "../../ios/lib/Foundation/PersonNames.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_Permissions_swift[] = {
#embed "../../ios/lib/Foundation/Permissions.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_Paths_swift[] = {
#embed "../../ios/lib/Foundation/Paths.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_PKCS12_swift[] = {
#embed "../../ios/lib/Foundation/PKCS12.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_Operation_swift[] = {
#embed "../../ios/lib/Foundation/Operation.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_OnDemand_swift[] = {
#embed "../../ios/lib/Foundation/OnDemand.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_Old_swift[] = {
#embed "../../ios/lib/Foundation/Old.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_Objects_swift[] = {
#embed "../../ios/lib/Foundation/Objects.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_NumbersRead_swift[] = {
#embed "../../ios/lib/Foundation/NumbersRead.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_NumberWords_swift[] = {
#embed "../../ios/lib/Foundation/NumberWords.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_NumberText_swift[] = {
#embed "../../ios/lib/Foundation/NumberText.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_NumberFormatter_swift[] = {
#embed "../../ios/lib/Foundation/NumberFormatter.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_Notifications_swift[] = {
#embed "../../ios/lib/Foundation/Notifications.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_NetServices_swift[] = {
#embed "../../ios/lib/Foundation/NetServices.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_Neighbours_swift[] = {
#embed "../../ios/lib/Foundation/Neighbours.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_NSString_swift[] = {
#embed "../../ios/lib/Foundation/NSString.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_NSAttributedString_swift[] = {
#embed "../../ios/lib/Foundation/NSAttributedString.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_More_swift[] = {
#embed "../../ios/lib/Foundation/More.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_Mirrors_swift[] = {
#embed "../../ios/lib/Foundation/Mirrors.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_MessagesKnown_swift[] = {
#embed "../../ios/lib/Foundation/MessagesKnown.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_Messages_swift[] = {
#embed "../../ios/lib/Foundation/Messages.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_Members_swift[] = {
#embed "../../ios/lib/Foundation/Members.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_MeasurementStyle_swift[] = {
#embed "../../ios/lib/Foundation/MeasurementStyle.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_MeasurementFormatter_swift[] = {
#embed "../../ios/lib/Foundation/MeasurementFormatter.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_Measurement_swift[] = {
#embed "../../ios/lib/Foundation/Measurement.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_Markdown_swift[] = {
#embed "../../ios/lib/Foundation/Markdown.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_LocaleText_swift[] = {
#embed "../../ios/lib/Foundation/LocaleText.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_LocaleNames_swift[] = {
#embed "../../ios/lib/Foundation/LocaleNames.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_Locale_swift[] = {
#embed "../../ios/lib/Foundation/Locale.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_Loading_swift[] = {
#embed "../../ios/lib/Foundation/Loading.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_Linguistic_swift[] = {
#embed "../../ios/lib/Foundation/Linguistic.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_Languages_swift[] = {
#embed "../../ios/lib/Foundation/Languages.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_Kinds_swift[] = {
#embed "../../ios/lib/Foundation/Kinds.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_Keys_swift[] = {
#embed "../../ios/lib/Foundation/Keys.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_KeychainNames_swift[] = {
#embed "../../ios/lib/Foundation/KeychainNames.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_Keychain_swift[] = {
#embed "../../ios/lib/Foundation/Keychain.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_JSONText_swift[] = {
#embed "../../ios/lib/Foundation/JSONText.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_JSONCoders_swift[] = {
#embed "../../ios/lib/Foundation/JSONCoders.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_JSON5_swift[] = {
#embed "../../ios/lib/Foundation/JSON5.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_ItemProvider_swift[] = {
#embed "../../ios/lib/Foundation/ItemProvider.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_HTTPMessages_swift[] = {
#embed "../../ios/lib/Foundation/HTTPMessages.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_HTTP2_swift[] = {
#embed "../../ios/lib/Foundation/HTTP2.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_Grammar_swift[] = {
#embed "../../ios/lib/Foundation/Grammar.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_Geometry_swift[] = {
#embed "../../ios/lib/Foundation/Geometry.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_FormatStyle_swift[] = {
#embed "../../ios/lib/Foundation/FormatStyle.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_FilesShared_swift[] = {
#embed "../../ios/lib/Foundation/FilesShared.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_Files_swift[] = {
#embed "../../ios/lib/Foundation/Files.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_FileWrapper_swift[] = {
#embed "../../ios/lib/Foundation/FileWrapper.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_FileManager_swift[] = {
#embed "../../ios/lib/Foundation/FileManager.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_Extensions_swift[] = {
#embed "../../ios/lib/Foundation/Extensions.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_Export_swift[] = {
#embed "../../ios/lib/Foundation/Export.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_Exceptions_swift[] = {
#embed "../../ios/lib/Foundation/Exceptions.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_Errors_swift[] = {
#embed "../../ios/lib/Foundation/Errors.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_ErrorNames_swift[] = {
#embed "../../ios/lib/Foundation/ErrorNames.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_ErrorCodes_swift[] = {
#embed "../../ios/lib/Foundation/ErrorCodes.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_DispatchData_swift[] = {
#embed "../../ios/lib/Foundation/DispatchData.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_DiscreteFormatStyle_swift[] = {
#embed "../../ios/lib/Foundation/DiscreteFormatStyle.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_Decimal_swift[] = {
#embed "../../ios/lib/Foundation/Decimal.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_DateTongues_swift[] = {
#embed "../../ios/lib/Foundation/DateTongues.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_DateStyle_swift[] = {
#embed "../../ios/lib/Foundation/DateStyle.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_DatePattern_swift[] = {
#embed "../../ios/lib/Foundation/DatePattern.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_DateIntervals_swift[] = {
#embed "../../ios/lib/Foundation/DateIntervals.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_DateFormatter_swift[] = {
#embed "../../ios/lib/Foundation/DateFormatter.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_DateFinder_swift[] = {
#embed "../../ios/lib/Foundation/DateFinder.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_DateEastern_swift[] = {
#embed "../../ios/lib/Foundation/DateEastern.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_DateComponentsFormatter_swift[] = {
#embed "../../ios/lib/Foundation/DateComponentsFormatter.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_Date_swift[] = {
#embed "../../ios/lib/Foundation/Date.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_DataDetector_swift[] = {
#embed "../../ios/lib/Foundation/DataDetector.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_Data_swift[] = {
#embed "../../ios/lib/Foundation/Data.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_Credentials_swift[] = {
#embed "../../ios/lib/Foundation/Credentials.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_CoreFoundation_swift[] = {
#embed "../../ios/lib/Foundation/CoreFoundation.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_Constants_swift[] = {
#embed "../../ios/lib/Foundation/Constants.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_Connections_swift[] = {
#embed "../../ios/lib/Foundation/Connections.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_Concepts_swift[] = {
#embed "../../ios/lib/Foundation/Concepts.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_Compressed_swift[] = {
#embed "../../ios/lib/Foundation/Compressed.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_ComponentsStyle_swift[] = {
#embed "../../ios/lib/Foundation/ComponentsStyle.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_ComponentStyles_swift[] = {
#embed "../../ios/lib/Foundation/ComponentStyles.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_CollectionsMore_swift[] = {
#embed "../../ios/lib/Foundation/CollectionsMore.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_Collections_swift[] = {
#embed "../../ios/lib/Foundation/Collections.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_CodingConfiguration_swift[] = {
#embed "../../ios/lib/Foundation/CodingConfiguration.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_CoderMore_swift[] = {
#embed "../../ios/lib/Foundation/CoderMore.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_Coder_swift[] = {
#embed "../../ios/lib/Foundation/Coder.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_CharacterSet_swift[] = {
#embed "../../ios/lib/Foundation/CharacterSet.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_CalendarSearch_swift[] = {
#embed "../../ios/lib/Foundation/CalendarSearch.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_Calendar_swift[] = {
#embed "../../ios/lib/Foundation/Calendar.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_CFTimes_swift[] = {
#embed "../../ios/lib/Foundation/CFTimes.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_CFTexts_swift[] = {
#embed "../../ios/lib/Foundation/CFTexts.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_CFStreams_swift[] = {
#embed "../../ios/lib/Foundation/CFStreams.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_CFSockets_swift[] = {
#embed "../../ios/lib/Foundation/CFSockets.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_CFPorts_swift[] = {
#embed "../../ios/lib/Foundation/CFPorts.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_CFParts_swift[] = {
#embed "../../ios/lib/Foundation/CFParts.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_CFNetServices_swift[] = {
#embed "../../ios/lib/Foundation/CFNetServices.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_CFNames_swift[] = {
#embed "../../ios/lib/Foundation/CFNames.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_CFHosts_swift[] = {
#embed "../../ios/lib/Foundation/CFHosts.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_CFFiles_swift[] = {
#embed "../../ios/lib/Foundation/CFFiles.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_CFErrors_swift[] = {
#embed "../../ios/lib/Foundation/CFErrors.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_CFCollections_swift[] = {
#embed "../../ios/lib/Foundation/CFCollections.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_Bundle_swift[] = {
#embed "../../ios/lib/Foundation/Bundle.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_Bridge_swift[] = {
#embed "../../ios/lib/Foundation/Bridge.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_AttributedStyles_swift[] = {
#embed "../../ios/lib/Foundation/AttributedStyles.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_AttributedString_swift[] = {
#embed "../../ios/lib/Foundation/AttributedString.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_AttributedRanges_swift[] = {
#embed "../../ios/lib/Foundation/AttributedRanges.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_AttributedMore_swift[] = {
#embed "../../ios/lib/Foundation/AttributedMore.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_AttributeValues_swift[] = {
#embed "../../ios/lib/Foundation/AttributeValues.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_AttributeScopes_swift[] = {
#embed "../../ios/lib/Foundation/AttributeScopes.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_AttributeObjects_swift[] = {
#embed "../../ios/lib/Foundation/AttributeObjects.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_AsyncText_swift[] = {
#embed "../../ios/lib/Foundation/AsyncText.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_Associated_swift[] = {
#embed "../../ios/lib/Foundation/Associated.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_Almanacs_swift[] = {
#embed "../../ios/lib/Foundation/Almanacs.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_AlmanacTables_swift[] = {
#embed "../../ios/lib/Foundation/AlmanacTables.swift" suffix(,)
10};
IN_A_ROW lib_Foundation_AccessControl_swift[] = {
#embed "../../ios/lib/Foundation/AccessControl.swift" suffix(,)
10};
IN_A_ROW lib_Dispatch_Time_swift[] = {
#embed "../../ios/lib/Dispatch/Time.swift" suffix(,)
10};
IN_A_ROW lib_Dispatch_Queue_swift[] = {
#embed "../../ios/lib/Dispatch/Queue.swift" suffix(,)
10};
IN_A_ROW lib_Dispatch_Data_swift[] = {
#embed "../../ios/lib/Dispatch/Data.swift" suffix(,)
10};
IN_A_ROW lib_Darwin_Types_swift[] = {
#embed "../../ios/lib/Darwin/Types.swift" suffix(,)
10};
IN_A_ROW lib_Darwin_Time_swift[] = {
#embed "../../ios/lib/Darwin/Time.swift" suffix(,)
10};
IN_A_ROW lib_Darwin_Threads_swift[] = {
#embed "../../ios/lib/Darwin/Threads.swift" suffix(,)
10};
IN_A_ROW lib_Darwin_Texts_swift[] = {
#embed "../../ios/lib/Darwin/Texts.swift" suffix(,)
10};
IN_A_ROW lib_Darwin_Sockets_swift[] = {
#embed "../../ios/lib/Darwin/Sockets.swift" suffix(,)
10};
IN_A_ROW lib_Darwin_Options_swift[] = {
#embed "../../ios/lib/Darwin/Options.swift" suffix(,)
10};
IN_A_ROW lib_Darwin_Numbers_swift[] = {
#embed "../../ios/lib/Darwin/Numbers.swift" suffix(,)
10};
IN_A_ROW lib_Darwin_Messages_swift[] = {
#embed "../../ios/lib/Darwin/Messages.swift" suffix(,)
10};
IN_A_ROW lib_Darwin_Memory_swift[] = {
#embed "../../ios/lib/Darwin/Memory.swift" suffix(,)
10};
IN_A_ROW lib_Darwin_Folders_swift[] = {
#embed "../../ios/lib/Darwin/Folders.swift" suffix(,)
10};
IN_A_ROW lib_Darwin_Files_swift[] = {
#embed "../../ios/lib/Darwin/Files.swift" suffix(,)
10};
IN_A_ROW lib_Darwin_Events_swift[] = {
#embed "../../ios/lib/Darwin/Events.swift" suffix(,)
10};
IN_A_ROW lib_Darwin_Errors_swift[] = {
#embed "../../ios/lib/Darwin/Errors.swift" suffix(,)
10};
IN_A_ROW lib_Darwin_Darwin_swift[] = {
#embed "../../ios/lib/Darwin/Darwin.swift" suffix(,)
10};
IN_A_ROW lib_Darwin_Constants_swift[] = {
#embed "../../ios/lib/Darwin/Constants.swift" suffix(,)
10};
IN_A_ROW lib_Darwin_Apple_swift[] = {
#embed "../../ios/lib/Darwin/Apple.swift" suffix(,)
10};
IN_A_ROW lib_CryptoKit_Spans_swift[] = {
#embed "../../ios/lib/CryptoKit/Spans.swift" suffix(,)
10};
IN_A_ROW lib_CryptoKit_KEM_swift[] = {
#embed "../../ios/lib/CryptoKit/KEM.swift" suffix(,)
10};
IN_A_ROW lib_CryptoKit_Hashes_swift[] = {
#embed "../../ios/lib/CryptoKit/Hashes.swift" suffix(,)
10};
IN_A_ROW lib_CryptoKit_HPKE_swift[] = {
#embed "../../ios/lib/CryptoKit/HPKE.swift" suffix(,)
10};
IN_A_ROW lib_CryptoKit_Enclave_swift[] = {
#embed "../../ios/lib/CryptoKit/Enclave.swift" suffix(,)
10};
IN_A_ROW lib_CryptoKit_DSA_swift[] = {
#embed "../../ios/lib/CryptoKit/DSA.swift" suffix(,)
10};
IN_A_ROW lib_CryptoKit_Curves_swift[] = {
#embed "../../ios/lib/CryptoKit/Curves.swift" suffix(,)
10};
IN_A_ROW lib_CryptoKit_Ciphers_swift[] = {
#embed "../../ios/lib/CryptoKit/Ciphers.swift" suffix(,)
10};
IN_A_ROW lib_Crypto_Crypto_swift[] = {
#embed "../../ios/lib/Crypto/Crypto.swift" suffix(,)
10};
IN_A_ROW lib_CoreFoundation_CoreFoundation_swift[] = {
#embed "../../ios/lib/CoreFoundation/CoreFoundation.swift" suffix(,)
10};
IN_A_ROW lib_Compression_Compression_swift[] = {
#embed "../../ios/lib/Compression/Compression.swift" suffix(,)
10};
IN_A_ROW lib_CommonCrypto_CommonCrypto_swift[] = {
#embed "../../ios/lib/CommonCrypto/CommonCrypto.swift" suffix(,)
10};
IN_A_ROW lib_Combine_Times_swift[] = {
#embed "../../ios/lib/Combine/Times.swift" suffix(,)
10};
IN_A_ROW lib_Combine_Subjects_swift[] = {
#embed "../../ios/lib/Combine/Subjects.swift" suffix(,)
10};
IN_A_ROW lib_Combine_Steps_swift[] = {
#embed "../../ios/lib/Combine/Steps.swift" suffix(,)
10};
IN_A_ROW lib_Combine_Sources_swift[] = {
#embed "../../ios/lib/Combine/Sources.swift" suffix(,)
10};
IN_A_ROW lib_Combine_OfFoundation_swift[] = {
#embed "../../ios/lib/Combine/OfFoundation.swift" suffix(,)
10};
IN_A_ROW lib_Combine_Known_swift[] = {
#embed "../../ios/lib/Combine/Known.swift" suffix(,)
10};
IN_A_ROW lib_Combine_Joins_swift[] = {
#embed "../../ios/lib/Combine/Joins.swift" suffix(,)
10};
IN_A_ROW lib_Combine_Combine_swift[] = {
#embed "../../ios/lib/Combine/Combine.swift" suffix(,)
10};
IN_A_ROW lib_C_src_sys_syscall_h[] = {
#embed "../../ios/lib/C/src/sys/syscall.h" suffix(,)
10};
IN_A_ROW lib_C_src_sys_random_h[] = {
#embed "../../ios/lib/C/src/sys/random.h" suffix(,)
10};
IN_A_ROW lib_C_src_zlib_c_z[] = {
#embed "../../ios/lib/C/src/zlib.c.z" suffix(,)
10};
IN_A_ROW lib_C_src_wide_c[] = {
#embed "../../ios/lib/C/src/wide.c" suffix(,)
10};
IN_A_ROW lib_C_src_wchar_c[] = {
#embed "../../ios/lib/C/src/wchar.c" suffix(,)
10};
IN_A_ROW lib_C_src_waiting_h[] = {
#embed "../../ios/lib/C/src/waiting.h" suffix(,)
10};
IN_A_ROW lib_C_src_time_c[] = {
#embed "../../ios/lib/C/src/time.c" suffix(,)
10};
IN_A_ROW lib_C_src_thread_c[] = {
#embed "../../ios/lib/C/src/thread.c" suffix(,)
10};
IN_A_ROW lib_C_src_system_c[] = {
#embed "../../ios/lib/C/src/system.c" suffix(,)
10};
IN_A_ROW lib_C_src_string_c[] = {
#embed "../../ios/lib/C/src/string.c" suffix(,)
10};
IN_A_ROW lib_C_src_stdio_c[] = {
#embed "../../ios/lib/C/src/stdio.c" suffix(,)
10};
IN_A_ROW lib_C_src_start_c[] = {
#embed "../../ios/lib/C/src/start.c" suffix(,)
10};
IN_A_ROW lib_C_src_sqlite3_c_z[] = {
#embed "../../ios/lib/C/src/sqlite3.c.z" suffix(,)
10};
IN_A_ROW lib_C_src_socket_c[] = {
#embed "../../ios/lib/C/src/socket.c" suffix(,)
10};
IN_A_ROW lib_C_src_small_c[] = {
#embed "../../ios/lib/C/src/small.c" suffix(,)
10};
IN_A_ROW lib_C_src_signal_c[] = {
#embed "../../ios/lib/C/src/signal.c" suffix(,)
10};
IN_A_ROW lib_C_src_ports_c[] = {
#embed "../../ios/lib/C/src/ports.c" suffix(,)
10};
IN_A_ROW lib_C_src_number_c[] = {
#embed "../../ios/lib/C/src/number.c" suffix(,)
10};
IN_A_ROW lib_C_src_native_h[] = {
#embed "../../ios/lib/C/src/native.h" suffix(,)
10};
IN_A_ROW lib_C_src_memory_c[] = {
#embed "../../ios/lib/C/src/memory.c" suffix(,)
10};
IN_A_ROW lib_C_src_math_c[] = {
#embed "../../ios/lib/C/src/math.c" suffix(,)
10};
IN_A_ROW lib_C_src_kernel_h[] = {
#embed "../../ios/lib/C/src/kernel.h" suffix(,)
10};
IN_A_ROW lib_C_src_kernel_c[] = {
#embed "../../ios/lib/C/src/kernel.c" suffix(,)
10};
IN_A_ROW lib_C_src_fts_c[] = {
#embed "../../ios/lib/C/src/fts.c" suffix(,)
10};
IN_A_ROW lib_C_src_format_c[] = {
#embed "../../ios/lib/C/src/format.c" suffix(,)
10};
IN_A_ROW lib_C_src_file_h[] = {
#embed "../../ios/lib/C/src/file.h" suffix(,)
10};
IN_A_ROW lib_C_src_ctype_c[] = {
#embed "../../ios/lib/C/src/ctype.c" suffix(,)
10};
IN_A_ROW lib_C_src_crypto_c[] = {
#embed "../../ios/lib/C/src/crypto.c" suffix(,)
10};
IN_A_ROW lib_C_src_apple_c[] = {
#embed "../../ios/lib/C/src/apple.c" suffix(,)
10};
IN_A_ROW lib_C_include_uuid_uuid_h[] = {
#embed "../../ios/lib/C/include/uuid/uuid.h" suffix(,)
10};
IN_A_ROW lib_C_include_sys_xattr_h[] = {
#embed "../../ios/lib/C/include/sys/xattr.h" suffix(,)
10};
IN_A_ROW lib_C_include_sys_wait_h[] = {
#embed "../../ios/lib/C/include/sys/wait.h" suffix(,)
10};
IN_A_ROW lib_C_include_sys_vsock_h[] = {
#embed "../../ios/lib/C/include/sys/vsock.h" suffix(,)
10};
IN_A_ROW lib_C_include_sys_utsname_h[] = {
#embed "../../ios/lib/C/include/sys/utsname.h" suffix(,)
10};
IN_A_ROW lib_C_include_sys_unistd_h[] = {
#embed "../../ios/lib/C/include/sys/unistd.h" suffix(,)
10};
IN_A_ROW lib_C_include_sys_un_h[] = {
#embed "../../ios/lib/C/include/sys/un.h" suffix(,)
10};
IN_A_ROW lib_C_include_sys_uio_h[] = {
#embed "../../ios/lib/C/include/sys/uio.h" suffix(,)
10};
IN_A_ROW lib_C_include_sys_ucred_h[] = {
#embed "../../ios/lib/C/include/sys/ucred.h" suffix(,)
10};
IN_A_ROW lib_C_include_sys_types_h[] = {
#embed "../../ios/lib/C/include/sys/types.h" suffix(,)
10};
IN_A_ROW lib_C_include_sys_ttycom_h[] = {
#embed "../../ios/lib/C/include/sys/ttycom.h" suffix(,)
10};
IN_A_ROW lib_C_include_sys_times_h[] = {
#embed "../../ios/lib/C/include/sys/times.h" suffix(,)
10};
IN_A_ROW lib_C_include_sys_timeb_h[] = {
#embed "../../ios/lib/C/include/sys/timeb.h" suffix(,)
10};
IN_A_ROW lib_C_include_sys_time_h[] = {
#embed "../../ios/lib/C/include/sys/time.h" suffix(,)
10};
IN_A_ROW lib_C_include_sys_termios_h[] = {
#embed "../../ios/lib/C/include/sys/termios.h" suffix(,)
10};
IN_A_ROW lib_C_include_sys_syslog_h[] = {
#embed "../../ios/lib/C/include/sys/syslog.h" suffix(,)
10};
IN_A_ROW lib_C_include_sys_syslimits_h[] = {
#embed "../../ios/lib/C/include/sys/syslimits.h" suffix(,)
10};
IN_A_ROW lib_C_include_sys_sysctl_h[] = {
#embed "../../ios/lib/C/include/sys/sysctl.h" suffix(,)
10};
IN_A_ROW lib_C_include_sys_statvfs_h[] = {
#embed "../../ios/lib/C/include/sys/statvfs.h" suffix(,)
10};
IN_A_ROW lib_C_include_sys_stat_h[] = {
#embed "../../ios/lib/C/include/sys/stat.h" suffix(,)
10};
IN_A_ROW lib_C_include_sys_spawn_h[] = {
#embed "../../ios/lib/C/include/sys/spawn.h" suffix(,)
10};
IN_A_ROW lib_C_include_sys_sockio_h[] = {
#embed "../../ios/lib/C/include/sys/sockio.h" suffix(,)
10};
IN_A_ROW lib_C_include_sys_socket_h[] = {
#embed "../../ios/lib/C/include/sys/socket.h" suffix(,)
10};
IN_A_ROW lib_C_include_sys_signal_h[] = {
#embed "../../ios/lib/C/include/sys/signal.h" suffix(,)
10};
IN_A_ROW lib_C_include_sys_shm_h[] = {
#embed "../../ios/lib/C/include/sys/shm.h" suffix(,)
10};
IN_A_ROW lib_C_include_sys_semaphore_h[] = {
#embed "../../ios/lib/C/include/sys/semaphore.h" suffix(,)
10};
IN_A_ROW lib_C_include_sys_sem_h[] = {
#embed "../../ios/lib/C/include/sys/sem.h" suffix(,)
10};
IN_A_ROW lib_C_include_sys_select_h[] = {
#embed "../../ios/lib/C/include/sys/select.h" suffix(,)
10};
IN_A_ROW lib_C_include_sys_resource_h[] = {
#embed "../../ios/lib/C/include/sys/resource.h" suffix(,)
10};
IN_A_ROW lib_C_include_sys_queue_h[] = {
#embed "../../ios/lib/C/include/sys/queue.h" suffix(,)
10};
IN_A_ROW lib_C_include_sys_qos_h[] = {
#embed "../../ios/lib/C/include/sys/qos.h" suffix(,)
10};
IN_A_ROW lib_C_include_sys_proc_h[] = {
#embed "../../ios/lib/C/include/sys/proc.h" suffix(,)
10};
IN_A_ROW lib_C_include_sys_poll_h[] = {
#embed "../../ios/lib/C/include/sys/poll.h" suffix(,)
10};
IN_A_ROW lib_C_include_sys_param_h[] = {
#embed "../../ios/lib/C/include/sys/param.h" suffix(,)
10};
IN_A_ROW lib_C_include_sys_mount_h[] = {
#embed "../../ios/lib/C/include/sys/mount.h" suffix(,)
10};
IN_A_ROW lib_C_include_sys_mman_h[] = {
#embed "../../ios/lib/C/include/sys/mman.h" suffix(,)
10};
IN_A_ROW lib_C_include_sys_ipc_h[] = {
#embed "../../ios/lib/C/include/sys/ipc.h" suffix(,)
10};
IN_A_ROW lib_C_include_sys_ioctl_h[] = {
#embed "../../ios/lib/C/include/sys/ioctl.h" suffix(,)
10};
IN_A_ROW lib_C_include_sys_ioccom_h[] = {
#embed "../../ios/lib/C/include/sys/ioccom.h" suffix(,)
10};
IN_A_ROW lib_C_include_sys_filio_h[] = {
#embed "../../ios/lib/C/include/sys/filio.h" suffix(,)
10};
IN_A_ROW lib_C_include_sys_file_h[] = {
#embed "../../ios/lib/C/include/sys/file.h" suffix(,)
10};
IN_A_ROW lib_C_include_sys_fcntl_h[] = {
#embed "../../ios/lib/C/include/sys/fcntl.h" suffix(,)
10};
IN_A_ROW lib_C_include_sys_event_h[] = {
#embed "../../ios/lib/C/include/sys/event.h" suffix(,)
10};
IN_A_ROW lib_C_include_sys_errno_h[] = {
#embed "../../ios/lib/C/include/sys/errno.h" suffix(,)
10};
IN_A_ROW lib_C_include_sys_endian_h[] = {
#embed "../../ios/lib/C/include/sys/endian.h" suffix(,)
10};
IN_A_ROW lib_C_include_sys_dirent_h[] = {
#embed "../../ios/lib/C/include/sys/dirent.h" suffix(,)
10};
IN_A_ROW lib_C_include_sys_clonefile_h[] = {
#embed "../../ios/lib/C/include/sys/clonefile.h" suffix(,)
10};
IN_A_ROW lib_C_include_sys_cdefs_h[] = {
#embed "../../ios/lib/C/include/sys/cdefs.h" suffix(,)
10};
IN_A_ROW lib_C_include_sys_appleapiopts_h[] = {
#embed "../../ios/lib/C/include/sys/appleapiopts.h" suffix(,)
10};
IN_A_ROW lib_C_include_sys__threads_h[] = {
#embed "../../ios/lib/C/include/sys/_threads.h" suffix(,)
10};
IN_A_ROW lib_C_include_pthread_stack_np_h[] = {
#embed "../../ios/lib/C/include/pthread/stack_np.h" suffix(,)
10};
IN_A_ROW lib_C_include_pthread_sched_h[] = {
#embed "../../ios/lib/C/include/pthread/sched.h" suffix(,)
10};
IN_A_ROW lib_C_include_pthread_qos_h[] = {
#embed "../../ios/lib/C/include/pthread/qos.h" suffix(,)
10};
IN_A_ROW lib_C_include_pthread_pthread_h[] = {
#embed "../../ios/lib/C/include/pthread/pthread.h" suffix(,)
10};
IN_A_ROW lib_C_include_pthread_introspection_h[] = {
#embed "../../ios/lib/C/include/pthread/introspection.h" suffix(,)
10};
IN_A_ROW lib_C_include_os_proc_h[] = {
#embed "../../ios/lib/C/include/os/proc.h" suffix(,)
10};
IN_A_ROW lib_C_include_os_overflow_h[] = {
#embed "../../ios/lib/C/include/os/overflow.h" suffix(,)
10};
IN_A_ROW lib_C_include_os_os_sync_wait_on_address_h[] = {
#embed "../../ios/lib/C/include/os/os_sync_wait_on_address.h" suffix(,)
10};
IN_A_ROW lib_C_include_os_lock_h[] = {
#embed "../../ios/lib/C/include/os/lock.h" suffix(,)
10};
IN_A_ROW lib_C_include_os_clock_h[] = {
#embed "../../ios/lib/C/include/os/clock.h" suffix(,)
10};
IN_A_ROW lib_C_include_os_base_h[] = {
#embed "../../ios/lib/C/include/os/base.h" suffix(,)
10};
IN_A_ROW lib_C_include_os_availability_h[] = {
#embed "../../ios/lib/C/include/os/availability.h" suffix(,)
10};
IN_A_ROW lib_C_include_netinet_udp_h[] = {
#embed "../../ios/lib/C/include/netinet/udp.h" suffix(,)
10};
IN_A_ROW lib_C_include_netinet_tcp_h[] = {
#embed "../../ios/lib/C/include/netinet/tcp.h" suffix(,)
10};
IN_A_ROW lib_C_include_netinet_ip_icmp_h[] = {
#embed "../../ios/lib/C/include/netinet/ip_icmp.h" suffix(,)
10};
IN_A_ROW lib_C_include_netinet_ip6_h[] = {
#embed "../../ios/lib/C/include/netinet/ip6.h" suffix(,)
10};
IN_A_ROW lib_C_include_netinet_ip_h[] = {
#embed "../../ios/lib/C/include/netinet/ip.h" suffix(,)
10};
IN_A_ROW lib_C_include_netinet_in_systm_h[] = {
#embed "../../ios/lib/C/include/netinet/in_systm.h" suffix(,)
10};
IN_A_ROW lib_C_include_netinet_in_h[] = {
#embed "../../ios/lib/C/include/netinet/in.h" suffix(,)
10};
IN_A_ROW lib_C_include_netinet_icmp6_h[] = {
#embed "../../ios/lib/C/include/netinet/icmp6.h" suffix(,)
10};
IN_A_ROW lib_C_include_net_if_types_h[] = {
#embed "../../ios/lib/C/include/net/if_types.h" suffix(,)
10};
IN_A_ROW lib_C_include_net_if_dl_h[] = {
#embed "../../ios/lib/C/include/net/if_dl.h" suffix(,)
10};
IN_A_ROW lib_C_include_net_if_h[] = {
#embed "../../ios/lib/C/include/net/if.h" suffix(,)
10};
IN_A_ROW lib_C_include_net_ethernet_h[] = {
#embed "../../ios/lib/C/include/net/ethernet.h" suffix(,)
10};
IN_A_ROW lib_C_include_malloc_malloc_h[] = {
#embed "../../ios/lib/C/include/malloc/malloc.h" suffix(,)
10};
IN_A_ROW lib_C_include_machine_endian_h[] = {
#embed "../../ios/lib/C/include/machine/endian.h" suffix(,)
10};
IN_A_ROW lib_C_include_mach_o_nlist_h[] = {
#embed "../../ios/lib/C/include/mach-o/nlist.h" suffix(,)
10};
IN_A_ROW lib_C_include_mach_o_loader_h[] = {
#embed "../../ios/lib/C/include/mach-o/loader.h" suffix(,)
10};
IN_A_ROW lib_C_include_mach_o_ldsyms_h[] = {
#embed "../../ios/lib/C/include/mach-o/ldsyms.h" suffix(,)
10};
IN_A_ROW lib_C_include_mach_o_getsect_h[] = {
#embed "../../ios/lib/C/include/mach-o/getsect.h" suffix(,)
10};
IN_A_ROW lib_C_include_mach_o_fat_h[] = {
#embed "../../ios/lib/C/include/mach-o/fat.h" suffix(,)
10};
IN_A_ROW lib_C_include_mach_o_dyld_h[] = {
#embed "../../ios/lib/C/include/mach-o/dyld.h" suffix(,)
10};
IN_A_ROW lib_C_include_mach_vm_types_h[] = {
#embed "../../ios/lib/C/include/mach/vm_types.h" suffix(,)
10};
IN_A_ROW lib_C_include_mach_vm_sync_h[] = {
#embed "../../ios/lib/C/include/mach/vm_sync.h" suffix(,)
10};
IN_A_ROW lib_C_include_mach_vm_statistics_h[] = {
#embed "../../ios/lib/C/include/mach/vm_statistics.h" suffix(,)
10};
IN_A_ROW lib_C_include_mach_vm_region_h[] = {
#embed "../../ios/lib/C/include/mach/vm_region.h" suffix(,)
10};
IN_A_ROW lib_C_include_mach_vm_purgable_h[] = {
#embed "../../ios/lib/C/include/mach/vm_purgable.h" suffix(,)
10};
IN_A_ROW lib_C_include_mach_vm_prot_h[] = {
#embed "../../ios/lib/C/include/mach/vm_prot.h" suffix(,)
10};
IN_A_ROW lib_C_include_mach_vm_param_h[] = {
#embed "../../ios/lib/C/include/mach/vm_param.h" suffix(,)
10};
IN_A_ROW lib_C_include_mach_vm_page_size_h[] = {
#embed "../../ios/lib/C/include/mach/vm_page_size.h" suffix(,)
10};
IN_A_ROW lib_C_include_mach_vm_map_h[] = {
#embed "../../ios/lib/C/include/mach/vm_map.h" suffix(,)
10};
IN_A_ROW lib_C_include_mach_vm_inherit_h[] = {
#embed "../../ios/lib/C/include/mach/vm_inherit.h" suffix(,)
10};
IN_A_ROW lib_C_include_mach_vm_behavior_h[] = {
#embed "../../ios/lib/C/include/mach/vm_behavior.h" suffix(,)
10};
IN_A_ROW lib_C_include_mach_time_value_h[] = {
#embed "../../ios/lib/C/include/mach/time_value.h" suffix(,)
10};
IN_A_ROW lib_C_include_mach_thread_switch_h[] = {
#embed "../../ios/lib/C/include/mach/thread_switch.h" suffix(,)
10};
IN_A_ROW lib_C_include_mach_thread_status_h[] = {
#embed "../../ios/lib/C/include/mach/thread_status.h" suffix(,)
10};
IN_A_ROW lib_C_include_mach_thread_policy_h[] = {
#embed "../../ios/lib/C/include/mach/thread_policy.h" suffix(,)
10};
IN_A_ROW lib_C_include_mach_thread_info_h[] = {
#embed "../../ios/lib/C/include/mach/thread_info.h" suffix(,)
10};
IN_A_ROW lib_C_include_mach_thread_act_h[] = {
#embed "../../ios/lib/C/include/mach/thread_act.h" suffix(,)
10};
IN_A_ROW lib_C_include_mach_task_special_ports_h[] = {
#embed "../../ios/lib/C/include/mach/task_special_ports.h" suffix(,)
10};
IN_A_ROW lib_C_include_mach_task_policy_h[] = {
#embed "../../ios/lib/C/include/mach/task_policy.h" suffix(,)
10};
IN_A_ROW lib_C_include_mach_task_info_h[] = {
#embed "../../ios/lib/C/include/mach/task_info.h" suffix(,)
10};
IN_A_ROW lib_C_include_mach_task_h[] = {
#embed "../../ios/lib/C/include/mach/task.h" suffix(,)
10};
IN_A_ROW lib_C_include_mach_sync_policy_h[] = {
#embed "../../ios/lib/C/include/mach/sync_policy.h" suffix(,)
10};
IN_A_ROW lib_C_include_mach_std_types_h[] = {
#embed "../../ios/lib/C/include/mach/std_types.h" suffix(,)
10};
IN_A_ROW lib_C_include_mach_semaphore_h[] = {
#embed "../../ios/lib/C/include/mach/semaphore.h" suffix(,)
10};
IN_A_ROW lib_C_include_mach_port_h[] = {
#embed "../../ios/lib/C/include/mach/port.h" suffix(,)
10};
IN_A_ROW lib_C_include_mach_policy_h[] = {
#embed "../../ios/lib/C/include/mach/policy.h" suffix(,)
10};
IN_A_ROW lib_C_include_mach_message_h[] = {
#embed "../../ios/lib/C/include/mach/message.h" suffix(,)
10};
IN_A_ROW lib_C_include_mach_machine_h[] = {
#embed "../../ios/lib/C/include/mach/machine.h" suffix(,)
10};
IN_A_ROW lib_C_include_mach_mach_vm_h[] = {
#embed "../../ios/lib/C/include/mach/mach_vm.h" suffix(,)
10};
IN_A_ROW lib_C_include_mach_mach_types_h[] = {
#embed "../../ios/lib/C/include/mach/mach_types.h" suffix(,)
10};
IN_A_ROW lib_C_include_mach_mach_traps_h[] = {
#embed "../../ios/lib/C/include/mach/mach_traps.h" suffix(,)
10};
IN_A_ROW lib_C_include_mach_mach_time_h[] = {
#embed "../../ios/lib/C/include/mach/mach_time.h" suffix(,)
10};
IN_A_ROW lib_C_include_mach_mach_port_h[] = {
#embed "../../ios/lib/C/include/mach/mach_port.h" suffix(,)
10};
IN_A_ROW lib_C_include_mach_mach_interface_h[] = {
#embed "../../ios/lib/C/include/mach/mach_interface.h" suffix(,)
10};
IN_A_ROW lib_C_include_mach_mach_init_h[] = {
#embed "../../ios/lib/C/include/mach/mach_init.h" suffix(,)
10};
IN_A_ROW lib_C_include_mach_mach_host_h[] = {
#embed "../../ios/lib/C/include/mach/mach_host.h" suffix(,)
10};
IN_A_ROW lib_C_include_mach_mach_error_h[] = {
#embed "../../ios/lib/C/include/mach/mach_error.h" suffix(,)
10};
IN_A_ROW lib_C_include_mach_mach_h[] = {
#embed "../../ios/lib/C/include/mach/mach.h" suffix(,)
10};
IN_A_ROW lib_C_include_mach_kern_return_h[] = {
#embed "../../ios/lib/C/include/mach/kern_return.h" suffix(,)
10};
IN_A_ROW lib_C_include_mach_host_info_h[] = {
#embed "../../ios/lib/C/include/mach/host_info.h" suffix(,)
10};
IN_A_ROW lib_C_include_mach_exception_types_h[] = {
#embed "../../ios/lib/C/include/mach/exception_types.h" suffix(,)
10};
IN_A_ROW lib_C_include_mach_error_h[] = {
#embed "../../ios/lib/C/include/mach/error.h" suffix(,)
10};
IN_A_ROW lib_C_include_mach_clock_types_h[] = {
#embed "../../ios/lib/C/include/mach/clock_types.h" suffix(,)
10};
IN_A_ROW lib_C_include_mach_clock_h[] = {
#embed "../../ios/lib/C/include/mach/clock.h" suffix(,)
10};
IN_A_ROW lib_C_include_mach_boolean_h[] = {
#embed "../../ios/lib/C/include/mach/boolean.h" suffix(,)
10};
IN_A_ROW lib_C_include_libkern__OSByteOrder_h[] = {
#embed "../../ios/lib/C/include/libkern/_OSByteOrder.h" suffix(,)
10};
IN_A_ROW lib_C_include_libkern_OSTypes_h[] = {
#embed "../../ios/lib/C/include/libkern/OSTypes.h" suffix(,)
10};
IN_A_ROW lib_C_include_libkern_OSSpinLockDeprecated_h[] = {
#embed "../../ios/lib/C/include/libkern/OSSpinLockDeprecated.h" suffix(,)
10};
IN_A_ROW lib_C_include_libkern_OSReturn_h[] = {
#embed "../../ios/lib/C/include/libkern/OSReturn.h" suffix(,)
10};
IN_A_ROW lib_C_include_libkern_OSCacheControl_h[] = {
#embed "../../ios/lib/C/include/libkern/OSCacheControl.h" suffix(,)
10};
IN_A_ROW lib_C_include_libkern_OSByteOrder_h[] = {
#embed "../../ios/lib/C/include/libkern/OSByteOrder.h" suffix(,)
10};
IN_A_ROW lib_C_include_libkern_OSAtomicQueue_h[] = {
#embed "../../ios/lib/C/include/libkern/OSAtomicQueue.h" suffix(,)
10};
IN_A_ROW lib_C_include_libkern_OSAtomicDeprecated_h[] = {
#embed "../../ios/lib/C/include/libkern/OSAtomicDeprecated.h" suffix(,)
10};
IN_A_ROW lib_C_include_libkern_OSAtomic_h[] = {
#embed "../../ios/lib/C/include/libkern/OSAtomic.h" suffix(,)
10};
IN_A_ROW lib_C_include_arpa_inet_h[] = {
#embed "../../ios/lib/C/include/arpa/inet.h" suffix(,)
10};
IN_A_ROW lib_C_include_CommonCrypto_CommonSymmetricKeywrap_h[] = {
#embed "../../ios/lib/C/include/CommonCrypto/CommonSymmetricKeywrap.h" suffix(,)
10};
IN_A_ROW lib_C_include_CommonCrypto_CommonRandom_h[] = {
#embed "../../ios/lib/C/include/CommonCrypto/CommonRandom.h" suffix(,)
10};
IN_A_ROW lib_C_include_CommonCrypto_CommonKeyDerivation_h[] = {
#embed "../../ios/lib/C/include/CommonCrypto/CommonKeyDerivation.h" suffix(,)
10};
IN_A_ROW lib_C_include_CommonCrypto_CommonHMAC_h[] = {
#embed "../../ios/lib/C/include/CommonCrypto/CommonHMAC.h" suffix(,)
10};
IN_A_ROW lib_C_include_CommonCrypto_CommonDigest_h[] = {
#embed "../../ios/lib/C/include/CommonCrypto/CommonDigest.h" suffix(,)
10};
IN_A_ROW lib_C_include_CommonCrypto_CommonCryptor_h[] = {
#embed "../../ios/lib/C/include/CommonCrypto/CommonCryptor.h" suffix(,)
10};
IN_A_ROW lib_C_include_CommonCrypto_CommonCryptoError_h[] = {
#embed "../../ios/lib/C/include/CommonCrypto/CommonCryptoError.h" suffix(,)
10};
IN_A_ROW lib_C_include_CommonCrypto_CommonCrypto_h[] = {
#embed "../../ios/lib/C/include/CommonCrypto/CommonCrypto.h" suffix(,)
10};
IN_A_ROW lib_C_include_zlib_h[] = {
#embed "../../ios/lib/C/include/zlib.h" suffix(,)
10};
IN_A_ROW lib_C_include_zconf_h[] = {
#embed "../../ios/lib/C/include/zconf.h" suffix(,)
10};
IN_A_ROW lib_C_include_xlocale_h[] = {
#embed "../../ios/lib/C/include/xlocale.h" suffix(,)
10};
IN_A_ROW lib_C_include_wctype_h[] = {
#embed "../../ios/lib/C/include/wctype.h" suffix(,)
10};
IN_A_ROW lib_C_include_wchar_h[] = {
#embed "../../ios/lib/C/include/wchar.h" suffix(,)
10};
IN_A_ROW lib_C_include_utime_h[] = {
#embed "../../ios/lib/C/include/utime.h" suffix(,)
10};
IN_A_ROW lib_C_include_util_h[] = {
#embed "../../ios/lib/C/include/util.h" suffix(,)
10};
IN_A_ROW lib_C_include_unistd_h[] = {
#embed "../../ios/lib/C/include/unistd.h" suffix(,)
10};
IN_A_ROW lib_C_include_ulimit_h[] = {
#embed "../../ios/lib/C/include/ulimit.h" suffix(,)
10};
IN_A_ROW lib_C_include_time_h[] = {
#embed "../../ios/lib/C/include/time.h" suffix(,)
10};
IN_A_ROW lib_C_include_termios_h[] = {
#embed "../../ios/lib/C/include/termios.h" suffix(,)
10};
IN_A_ROW lib_C_include_syslog_h[] = {
#embed "../../ios/lib/C/include/syslog.h" suffix(,)
10};
IN_A_ROW lib_C_include_sysexits_h[] = {
#embed "../../ios/lib/C/include/sysexits.h" suffix(,)
10};
IN_A_ROW lib_C_include_strings_h[] = {
#embed "../../ios/lib/C/include/strings.h" suffix(,)
10};
IN_A_ROW lib_C_include_string_h[] = {
#embed "../../ios/lib/C/include/string.h" suffix(,)
10};
IN_A_ROW lib_C_include_stdnoreturn_h[] = {
#embed "../../ios/lib/C/include/stdnoreturn.h" suffix(,)
10};
IN_A_ROW lib_C_include_stdlib_h[] = {
#embed "../../ios/lib/C/include/stdlib.h" suffix(,)
10};
IN_A_ROW lib_C_include_stdio_h[] = {
#embed "../../ios/lib/C/include/stdio.h" suffix(,)
10};
IN_A_ROW lib_C_include_stdint_h[] = {
#embed "../../ios/lib/C/include/stdint.h" suffix(,)
10};
IN_A_ROW lib_C_include_stddef_h[] = {
#embed "../../ios/lib/C/include/stddef.h" suffix(,)
10};
IN_A_ROW lib_C_include_stdbool_h[] = {
#embed "../../ios/lib/C/include/stdbool.h" suffix(,)
10};
IN_A_ROW lib_C_include_stdatomic_h[] = {
#embed "../../ios/lib/C/include/stdatomic.h" suffix(,)
10};
IN_A_ROW lib_C_include_stdarg_h[] = {
#embed "../../ios/lib/C/include/stdarg.h" suffix(,)
10};
IN_A_ROW lib_C_include_stdalign_h[] = {
#embed "../../ios/lib/C/include/stdalign.h" suffix(,)
10};
IN_A_ROW lib_C_include_standards_h[] = {
#embed "../../ios/lib/C/include/standards.h" suffix(,)
10};
IN_A_ROW lib_C_include_sqlite3_h[] = {
#embed "../../ios/lib/C/include/sqlite3.h" suffix(,)
10};
IN_A_ROW lib_C_include_spawn_h[] = {
#embed "../../ios/lib/C/include/spawn.h" suffix(,)
10};
IN_A_ROW lib_C_include_signal_h[] = {
#embed "../../ios/lib/C/include/signal.h" suffix(,)
10};
IN_A_ROW lib_C_include_setjmp_h[] = {
#embed "../../ios/lib/C/include/setjmp.h" suffix(,)
10};
IN_A_ROW lib_C_include_semaphore_h[] = {
#embed "../../ios/lib/C/include/semaphore.h" suffix(,)
10};
IN_A_ROW lib_C_include_search_h[] = {
#embed "../../ios/lib/C/include/search.h" suffix(,)
10};
IN_A_ROW lib_C_include_sched_h[] = {
#embed "../../ios/lib/C/include/sched.h" suffix(,)
10};
IN_A_ROW lib_C_include_removefile_h[] = {
#embed "../../ios/lib/C/include/removefile.h" suffix(,)
10};
IN_A_ROW lib_C_include_regex_h[] = {
#embed "../../ios/lib/C/include/regex.h" suffix(,)
10};
IN_A_ROW lib_C_include_pwd_h[] = {
#embed "../../ios/lib/C/include/pwd.h" suffix(,)
10};
IN_A_ROW lib_C_include_pthread_h[] = {
#embed "../../ios/lib/C/include/pthread.h" suffix(,)
10};
IN_A_ROW lib_C_include_poll_h[] = {
#embed "../../ios/lib/C/include/poll.h" suffix(,)
10};
IN_A_ROW lib_C_include_paths_h[] = {
#embed "../../ios/lib/C/include/paths.h" suffix(,)
10};
IN_A_ROW lib_C_include_nl_types_h[] = {
#embed "../../ios/lib/C/include/nl_types.h" suffix(,)
10};
IN_A_ROW lib_C_include_netdb_h[] = {
#embed "../../ios/lib/C/include/netdb.h" suffix(,)
10};
IN_A_ROW lib_C_include_memory_h[] = {
#embed "../../ios/lib/C/include/memory.h" suffix(,)
10};
IN_A_ROW lib_C_include_math_h[] = {
#embed "../../ios/lib/C/include/math.h" suffix(,)
10};
IN_A_ROW lib_C_include_locale_h[] = {
#embed "../../ios/lib/C/include/locale.h" suffix(,)
10};
IN_A_ROW lib_C_include_limits_h[] = {
#embed "../../ios/lib/C/include/limits.h" suffix(,)
10};
IN_A_ROW lib_C_include_libgen_h[] = {
#embed "../../ios/lib/C/include/libgen.h" suffix(,)
10};
IN_A_ROW lib_C_include_iso646_h[] = {
#embed "../../ios/lib/C/include/iso646.h" suffix(,)
10};
IN_A_ROW lib_C_include_inttypes_h[] = {
#embed "../../ios/lib/C/include/inttypes.h" suffix(,)
10};
IN_A_ROW lib_C_include_ifaddrs_h[] = {
#embed "../../ios/lib/C/include/ifaddrs.h" suffix(,)
10};
IN_A_ROW lib_C_include_grp_h[] = {
#embed "../../ios/lib/C/include/grp.h" suffix(,)
10};
IN_A_ROW lib_C_include_glob_h[] = {
#embed "../../ios/lib/C/include/glob.h" suffix(,)
10};
IN_A_ROW lib_C_include_getopt_h[] = {
#embed "../../ios/lib/C/include/getopt.h" suffix(,)
10};
IN_A_ROW lib_C_include_gethostuuid_h[] = {
#embed "../../ios/lib/C/include/gethostuuid.h" suffix(,)
10};
IN_A_ROW lib_C_include_fts_h[] = {
#embed "../../ios/lib/C/include/fts.h" suffix(,)
10};
IN_A_ROW lib_C_include_fnmatch_h[] = {
#embed "../../ios/lib/C/include/fnmatch.h" suffix(,)
10};
IN_A_ROW lib_C_include_float_h[] = {
#embed "../../ios/lib/C/include/float.h" suffix(,)
10};
IN_A_ROW lib_C_include_fenv_h[] = {
#embed "../../ios/lib/C/include/fenv.h" suffix(,)
10};
IN_A_ROW lib_C_include_fcntl_h[] = {
#embed "../../ios/lib/C/include/fcntl.h" suffix(,)
10};
IN_A_ROW lib_C_include_execinfo_h[] = {
#embed "../../ios/lib/C/include/execinfo.h" suffix(,)
10};
IN_A_ROW lib_C_include_errno_h[] = {
#embed "../../ios/lib/C/include/errno.h" suffix(,)
10};
IN_A_ROW lib_C_include_err_h[] = {
#embed "../../ios/lib/C/include/err.h" suffix(,)
10};
IN_A_ROW lib_C_include_dlfcn_h[] = {
#embed "../../ios/lib/C/include/dlfcn.h" suffix(,)
10};
IN_A_ROW lib_C_include_dirent_h[] = {
#embed "../../ios/lib/C/include/dirent.h" suffix(,)
10};
IN_A_ROW lib_C_include_ctype_h[] = {
#embed "../../ios/lib/C/include/ctype.h" suffix(,)
10};
IN_A_ROW lib_C_include_crt_externs_h[] = {
#embed "../../ios/lib/C/include/crt_externs.h" suffix(,)
10};
IN_A_ROW lib_C_include_copyfile_h[] = {
#embed "../../ios/lib/C/include/copyfile.h" suffix(,)
10};
IN_A_ROW lib_C_include_assert_h[] = {
#embed "../../ios/lib/C/include/assert.h" suffix(,)
10};
IN_A_ROW lib_C_include_alloca_h[] = {
#embed "../../ios/lib/C/include/alloca.h" suffix(,)
10};
IN_A_ROW lib_C_include__types_h[] = {
#embed "../../ios/lib/C/include/_types.h" suffix(,)
10};
IN_A_ROW lib_C_include_TargetConditionals_h[] = {
#embed "../../ios/lib/C/include/TargetConditionals.h" suffix(,)
10};
IN_A_ROW lib_C_include_MacTypes_h[] = {
#embed "../../ios/lib/C/include/MacTypes.h" suffix(,)
10};
IN_A_ROW lib_C_include_ConditionalMacros_h[] = {
#embed "../../ios/lib/C/include/ConditionalMacros.h" suffix(,)
10};
IN_A_ROW lib_C_include_AvailabilityVersions_h[] = {
#embed "../../ios/lib/C/include/AvailabilityVersions.h" suffix(,)
10};
IN_A_ROW lib_C_include_AvailabilityMacros_h[] = {
#embed "../../ios/lib/C/include/AvailabilityMacros.h" suffix(,)
10};
IN_A_ROW lib_C_include_AvailabilityInternal_h[] = {
#embed "../../ios/lib/C/include/AvailabilityInternal.h" suffix(,)
10};
IN_A_ROW lib_C_include_Availability_h[] = {
#embed "../../ios/lib/C/include/Availability.h" suffix(,)
10};
IN_A_ROW lib_C_Darwin_names[] = {
#embed "../../ios/lib/C/Darwin.names" suffix(,)
10};
IN_A_ROW lib_Builtin_Builtin_swift[] = {
#embed "../../ios/lib/Builtin/Builtin.swift" suffix(,)
10};

static const struct {
  const char *name;
  const uint8_t *text;
  size_t length;
} files[] = {
    {"lib/Builtin/Builtin.swift", lib_Builtin_Builtin_swift, sizeof lib_Builtin_Builtin_swift - 1},
    {"lib/C/Darwin.names", lib_C_Darwin_names, sizeof lib_C_Darwin_names - 1},
    {"lib/C/include/Availability.h", lib_C_include_Availability_h, sizeof lib_C_include_Availability_h - 1},
    {"lib/C/include/AvailabilityInternal.h", lib_C_include_AvailabilityInternal_h, sizeof lib_C_include_AvailabilityInternal_h - 1},
    {"lib/C/include/AvailabilityMacros.h", lib_C_include_AvailabilityMacros_h, sizeof lib_C_include_AvailabilityMacros_h - 1},
    {"lib/C/include/AvailabilityVersions.h", lib_C_include_AvailabilityVersions_h, sizeof lib_C_include_AvailabilityVersions_h - 1},
    {"lib/C/include/ConditionalMacros.h", lib_C_include_ConditionalMacros_h, sizeof lib_C_include_ConditionalMacros_h - 1},
    {"lib/C/include/MacTypes.h", lib_C_include_MacTypes_h, sizeof lib_C_include_MacTypes_h - 1},
    {"lib/C/include/TargetConditionals.h", lib_C_include_TargetConditionals_h, sizeof lib_C_include_TargetConditionals_h - 1},
    {"lib/C/include/_types.h", lib_C_include__types_h, sizeof lib_C_include__types_h - 1},
    {"lib/C/include/alloca.h", lib_C_include_alloca_h, sizeof lib_C_include_alloca_h - 1},
    {"lib/C/include/assert.h", lib_C_include_assert_h, sizeof lib_C_include_assert_h - 1},
    {"lib/C/include/copyfile.h", lib_C_include_copyfile_h, sizeof lib_C_include_copyfile_h - 1},
    {"lib/C/include/crt_externs.h", lib_C_include_crt_externs_h, sizeof lib_C_include_crt_externs_h - 1},
    {"lib/C/include/ctype.h", lib_C_include_ctype_h, sizeof lib_C_include_ctype_h - 1},
    {"lib/C/include/dirent.h", lib_C_include_dirent_h, sizeof lib_C_include_dirent_h - 1},
    {"lib/C/include/dlfcn.h", lib_C_include_dlfcn_h, sizeof lib_C_include_dlfcn_h - 1},
    {"lib/C/include/err.h", lib_C_include_err_h, sizeof lib_C_include_err_h - 1},
    {"lib/C/include/errno.h", lib_C_include_errno_h, sizeof lib_C_include_errno_h - 1},
    {"lib/C/include/execinfo.h", lib_C_include_execinfo_h, sizeof lib_C_include_execinfo_h - 1},
    {"lib/C/include/fcntl.h", lib_C_include_fcntl_h, sizeof lib_C_include_fcntl_h - 1},
    {"lib/C/include/fenv.h", lib_C_include_fenv_h, sizeof lib_C_include_fenv_h - 1},
    {"lib/C/include/float.h", lib_C_include_float_h, sizeof lib_C_include_float_h - 1},
    {"lib/C/include/fnmatch.h", lib_C_include_fnmatch_h, sizeof lib_C_include_fnmatch_h - 1},
    {"lib/C/include/fts.h", lib_C_include_fts_h, sizeof lib_C_include_fts_h - 1},
    {"lib/C/include/gethostuuid.h", lib_C_include_gethostuuid_h, sizeof lib_C_include_gethostuuid_h - 1},
    {"lib/C/include/getopt.h", lib_C_include_getopt_h, sizeof lib_C_include_getopt_h - 1},
    {"lib/C/include/glob.h", lib_C_include_glob_h, sizeof lib_C_include_glob_h - 1},
    {"lib/C/include/grp.h", lib_C_include_grp_h, sizeof lib_C_include_grp_h - 1},
    {"lib/C/include/ifaddrs.h", lib_C_include_ifaddrs_h, sizeof lib_C_include_ifaddrs_h - 1},
    {"lib/C/include/inttypes.h", lib_C_include_inttypes_h, sizeof lib_C_include_inttypes_h - 1},
    {"lib/C/include/iso646.h", lib_C_include_iso646_h, sizeof lib_C_include_iso646_h - 1},
    {"lib/C/include/libgen.h", lib_C_include_libgen_h, sizeof lib_C_include_libgen_h - 1},
    {"lib/C/include/limits.h", lib_C_include_limits_h, sizeof lib_C_include_limits_h - 1},
    {"lib/C/include/locale.h", lib_C_include_locale_h, sizeof lib_C_include_locale_h - 1},
    {"lib/C/include/math.h", lib_C_include_math_h, sizeof lib_C_include_math_h - 1},
    {"lib/C/include/memory.h", lib_C_include_memory_h, sizeof lib_C_include_memory_h - 1},
    {"lib/C/include/netdb.h", lib_C_include_netdb_h, sizeof lib_C_include_netdb_h - 1},
    {"lib/C/include/nl_types.h", lib_C_include_nl_types_h, sizeof lib_C_include_nl_types_h - 1},
    {"lib/C/include/paths.h", lib_C_include_paths_h, sizeof lib_C_include_paths_h - 1},
    {"lib/C/include/poll.h", lib_C_include_poll_h, sizeof lib_C_include_poll_h - 1},
    {"lib/C/include/pthread.h", lib_C_include_pthread_h, sizeof lib_C_include_pthread_h - 1},
    {"lib/C/include/pwd.h", lib_C_include_pwd_h, sizeof lib_C_include_pwd_h - 1},
    {"lib/C/include/regex.h", lib_C_include_regex_h, sizeof lib_C_include_regex_h - 1},
    {"lib/C/include/removefile.h", lib_C_include_removefile_h, sizeof lib_C_include_removefile_h - 1},
    {"lib/C/include/sched.h", lib_C_include_sched_h, sizeof lib_C_include_sched_h - 1},
    {"lib/C/include/search.h", lib_C_include_search_h, sizeof lib_C_include_search_h - 1},
    {"lib/C/include/semaphore.h", lib_C_include_semaphore_h, sizeof lib_C_include_semaphore_h - 1},
    {"lib/C/include/setjmp.h", lib_C_include_setjmp_h, sizeof lib_C_include_setjmp_h - 1},
    {"lib/C/include/signal.h", lib_C_include_signal_h, sizeof lib_C_include_signal_h - 1},
    {"lib/C/include/spawn.h", lib_C_include_spawn_h, sizeof lib_C_include_spawn_h - 1},
    {"lib/C/include/sqlite3.h", lib_C_include_sqlite3_h, sizeof lib_C_include_sqlite3_h - 1},
    {"lib/C/include/standards.h", lib_C_include_standards_h, sizeof lib_C_include_standards_h - 1},
    {"lib/C/include/stdalign.h", lib_C_include_stdalign_h, sizeof lib_C_include_stdalign_h - 1},
    {"lib/C/include/stdarg.h", lib_C_include_stdarg_h, sizeof lib_C_include_stdarg_h - 1},
    {"lib/C/include/stdatomic.h", lib_C_include_stdatomic_h, sizeof lib_C_include_stdatomic_h - 1},
    {"lib/C/include/stdbool.h", lib_C_include_stdbool_h, sizeof lib_C_include_stdbool_h - 1},
    {"lib/C/include/stddef.h", lib_C_include_stddef_h, sizeof lib_C_include_stddef_h - 1},
    {"lib/C/include/stdint.h", lib_C_include_stdint_h, sizeof lib_C_include_stdint_h - 1},
    {"lib/C/include/stdio.h", lib_C_include_stdio_h, sizeof lib_C_include_stdio_h - 1},
    {"lib/C/include/stdlib.h", lib_C_include_stdlib_h, sizeof lib_C_include_stdlib_h - 1},
    {"lib/C/include/stdnoreturn.h", lib_C_include_stdnoreturn_h, sizeof lib_C_include_stdnoreturn_h - 1},
    {"lib/C/include/string.h", lib_C_include_string_h, sizeof lib_C_include_string_h - 1},
    {"lib/C/include/strings.h", lib_C_include_strings_h, sizeof lib_C_include_strings_h - 1},
    {"lib/C/include/sysexits.h", lib_C_include_sysexits_h, sizeof lib_C_include_sysexits_h - 1},
    {"lib/C/include/syslog.h", lib_C_include_syslog_h, sizeof lib_C_include_syslog_h - 1},
    {"lib/C/include/termios.h", lib_C_include_termios_h, sizeof lib_C_include_termios_h - 1},
    {"lib/C/include/time.h", lib_C_include_time_h, sizeof lib_C_include_time_h - 1},
    {"lib/C/include/ulimit.h", lib_C_include_ulimit_h, sizeof lib_C_include_ulimit_h - 1},
    {"lib/C/include/unistd.h", lib_C_include_unistd_h, sizeof lib_C_include_unistd_h - 1},
    {"lib/C/include/util.h", lib_C_include_util_h, sizeof lib_C_include_util_h - 1},
    {"lib/C/include/utime.h", lib_C_include_utime_h, sizeof lib_C_include_utime_h - 1},
    {"lib/C/include/wchar.h", lib_C_include_wchar_h, sizeof lib_C_include_wchar_h - 1},
    {"lib/C/include/wctype.h", lib_C_include_wctype_h, sizeof lib_C_include_wctype_h - 1},
    {"lib/C/include/xlocale.h", lib_C_include_xlocale_h, sizeof lib_C_include_xlocale_h - 1},
    {"lib/C/include/zconf.h", lib_C_include_zconf_h, sizeof lib_C_include_zconf_h - 1},
    {"lib/C/include/zlib.h", lib_C_include_zlib_h, sizeof lib_C_include_zlib_h - 1},
    {"lib/C/include/CommonCrypto/CommonCrypto.h", lib_C_include_CommonCrypto_CommonCrypto_h, sizeof lib_C_include_CommonCrypto_CommonCrypto_h - 1},
    {"lib/C/include/CommonCrypto/CommonCryptoError.h", lib_C_include_CommonCrypto_CommonCryptoError_h, sizeof lib_C_include_CommonCrypto_CommonCryptoError_h - 1},
    {"lib/C/include/CommonCrypto/CommonCryptor.h", lib_C_include_CommonCrypto_CommonCryptor_h, sizeof lib_C_include_CommonCrypto_CommonCryptor_h - 1},
    {"lib/C/include/CommonCrypto/CommonDigest.h", lib_C_include_CommonCrypto_CommonDigest_h, sizeof lib_C_include_CommonCrypto_CommonDigest_h - 1},
    {"lib/C/include/CommonCrypto/CommonHMAC.h", lib_C_include_CommonCrypto_CommonHMAC_h, sizeof lib_C_include_CommonCrypto_CommonHMAC_h - 1},
    {"lib/C/include/CommonCrypto/CommonKeyDerivation.h", lib_C_include_CommonCrypto_CommonKeyDerivation_h, sizeof lib_C_include_CommonCrypto_CommonKeyDerivation_h - 1},
    {"lib/C/include/CommonCrypto/CommonRandom.h", lib_C_include_CommonCrypto_CommonRandom_h, sizeof lib_C_include_CommonCrypto_CommonRandom_h - 1},
    {"lib/C/include/CommonCrypto/CommonSymmetricKeywrap.h", lib_C_include_CommonCrypto_CommonSymmetricKeywrap_h, sizeof lib_C_include_CommonCrypto_CommonSymmetricKeywrap_h - 1},
    {"lib/C/include/arpa/inet.h", lib_C_include_arpa_inet_h, sizeof lib_C_include_arpa_inet_h - 1},
    {"lib/C/include/libkern/OSAtomic.h", lib_C_include_libkern_OSAtomic_h, sizeof lib_C_include_libkern_OSAtomic_h - 1},
    {"lib/C/include/libkern/OSAtomicDeprecated.h", lib_C_include_libkern_OSAtomicDeprecated_h, sizeof lib_C_include_libkern_OSAtomicDeprecated_h - 1},
    {"lib/C/include/libkern/OSAtomicQueue.h", lib_C_include_libkern_OSAtomicQueue_h, sizeof lib_C_include_libkern_OSAtomicQueue_h - 1},
    {"lib/C/include/libkern/OSByteOrder.h", lib_C_include_libkern_OSByteOrder_h, sizeof lib_C_include_libkern_OSByteOrder_h - 1},
    {"lib/C/include/libkern/OSCacheControl.h", lib_C_include_libkern_OSCacheControl_h, sizeof lib_C_include_libkern_OSCacheControl_h - 1},
    {"lib/C/include/libkern/OSReturn.h", lib_C_include_libkern_OSReturn_h, sizeof lib_C_include_libkern_OSReturn_h - 1},
    {"lib/C/include/libkern/OSSpinLockDeprecated.h", lib_C_include_libkern_OSSpinLockDeprecated_h, sizeof lib_C_include_libkern_OSSpinLockDeprecated_h - 1},
    {"lib/C/include/libkern/OSTypes.h", lib_C_include_libkern_OSTypes_h, sizeof lib_C_include_libkern_OSTypes_h - 1},
    {"lib/C/include/libkern/_OSByteOrder.h", lib_C_include_libkern__OSByteOrder_h, sizeof lib_C_include_libkern__OSByteOrder_h - 1},
    {"lib/C/include/mach/boolean.h", lib_C_include_mach_boolean_h, sizeof lib_C_include_mach_boolean_h - 1},
    {"lib/C/include/mach/clock.h", lib_C_include_mach_clock_h, sizeof lib_C_include_mach_clock_h - 1},
    {"lib/C/include/mach/clock_types.h", lib_C_include_mach_clock_types_h, sizeof lib_C_include_mach_clock_types_h - 1},
    {"lib/C/include/mach/error.h", lib_C_include_mach_error_h, sizeof lib_C_include_mach_error_h - 1},
    {"lib/C/include/mach/exception_types.h", lib_C_include_mach_exception_types_h, sizeof lib_C_include_mach_exception_types_h - 1},
    {"lib/C/include/mach/host_info.h", lib_C_include_mach_host_info_h, sizeof lib_C_include_mach_host_info_h - 1},
    {"lib/C/include/mach/kern_return.h", lib_C_include_mach_kern_return_h, sizeof lib_C_include_mach_kern_return_h - 1},
    {"lib/C/include/mach/mach.h", lib_C_include_mach_mach_h, sizeof lib_C_include_mach_mach_h - 1},
    {"lib/C/include/mach/mach_error.h", lib_C_include_mach_mach_error_h, sizeof lib_C_include_mach_mach_error_h - 1},
    {"lib/C/include/mach/mach_host.h", lib_C_include_mach_mach_host_h, sizeof lib_C_include_mach_mach_host_h - 1},
    {"lib/C/include/mach/mach_init.h", lib_C_include_mach_mach_init_h, sizeof lib_C_include_mach_mach_init_h - 1},
    {"lib/C/include/mach/mach_interface.h", lib_C_include_mach_mach_interface_h, sizeof lib_C_include_mach_mach_interface_h - 1},
    {"lib/C/include/mach/mach_port.h", lib_C_include_mach_mach_port_h, sizeof lib_C_include_mach_mach_port_h - 1},
    {"lib/C/include/mach/mach_time.h", lib_C_include_mach_mach_time_h, sizeof lib_C_include_mach_mach_time_h - 1},
    {"lib/C/include/mach/mach_traps.h", lib_C_include_mach_mach_traps_h, sizeof lib_C_include_mach_mach_traps_h - 1},
    {"lib/C/include/mach/mach_types.h", lib_C_include_mach_mach_types_h, sizeof lib_C_include_mach_mach_types_h - 1},
    {"lib/C/include/mach/mach_vm.h", lib_C_include_mach_mach_vm_h, sizeof lib_C_include_mach_mach_vm_h - 1},
    {"lib/C/include/mach/machine.h", lib_C_include_mach_machine_h, sizeof lib_C_include_mach_machine_h - 1},
    {"lib/C/include/mach/message.h", lib_C_include_mach_message_h, sizeof lib_C_include_mach_message_h - 1},
    {"lib/C/include/mach/policy.h", lib_C_include_mach_policy_h, sizeof lib_C_include_mach_policy_h - 1},
    {"lib/C/include/mach/port.h", lib_C_include_mach_port_h, sizeof lib_C_include_mach_port_h - 1},
    {"lib/C/include/mach/semaphore.h", lib_C_include_mach_semaphore_h, sizeof lib_C_include_mach_semaphore_h - 1},
    {"lib/C/include/mach/std_types.h", lib_C_include_mach_std_types_h, sizeof lib_C_include_mach_std_types_h - 1},
    {"lib/C/include/mach/sync_policy.h", lib_C_include_mach_sync_policy_h, sizeof lib_C_include_mach_sync_policy_h - 1},
    {"lib/C/include/mach/task.h", lib_C_include_mach_task_h, sizeof lib_C_include_mach_task_h - 1},
    {"lib/C/include/mach/task_info.h", lib_C_include_mach_task_info_h, sizeof lib_C_include_mach_task_info_h - 1},
    {"lib/C/include/mach/task_policy.h", lib_C_include_mach_task_policy_h, sizeof lib_C_include_mach_task_policy_h - 1},
    {"lib/C/include/mach/task_special_ports.h", lib_C_include_mach_task_special_ports_h, sizeof lib_C_include_mach_task_special_ports_h - 1},
    {"lib/C/include/mach/thread_act.h", lib_C_include_mach_thread_act_h, sizeof lib_C_include_mach_thread_act_h - 1},
    {"lib/C/include/mach/thread_info.h", lib_C_include_mach_thread_info_h, sizeof lib_C_include_mach_thread_info_h - 1},
    {"lib/C/include/mach/thread_policy.h", lib_C_include_mach_thread_policy_h, sizeof lib_C_include_mach_thread_policy_h - 1},
    {"lib/C/include/mach/thread_status.h", lib_C_include_mach_thread_status_h, sizeof lib_C_include_mach_thread_status_h - 1},
    {"lib/C/include/mach/thread_switch.h", lib_C_include_mach_thread_switch_h, sizeof lib_C_include_mach_thread_switch_h - 1},
    {"lib/C/include/mach/time_value.h", lib_C_include_mach_time_value_h, sizeof lib_C_include_mach_time_value_h - 1},
    {"lib/C/include/mach/vm_behavior.h", lib_C_include_mach_vm_behavior_h, sizeof lib_C_include_mach_vm_behavior_h - 1},
    {"lib/C/include/mach/vm_inherit.h", lib_C_include_mach_vm_inherit_h, sizeof lib_C_include_mach_vm_inherit_h - 1},
    {"lib/C/include/mach/vm_map.h", lib_C_include_mach_vm_map_h, sizeof lib_C_include_mach_vm_map_h - 1},
    {"lib/C/include/mach/vm_page_size.h", lib_C_include_mach_vm_page_size_h, sizeof lib_C_include_mach_vm_page_size_h - 1},
    {"lib/C/include/mach/vm_param.h", lib_C_include_mach_vm_param_h, sizeof lib_C_include_mach_vm_param_h - 1},
    {"lib/C/include/mach/vm_prot.h", lib_C_include_mach_vm_prot_h, sizeof lib_C_include_mach_vm_prot_h - 1},
    {"lib/C/include/mach/vm_purgable.h", lib_C_include_mach_vm_purgable_h, sizeof lib_C_include_mach_vm_purgable_h - 1},
    {"lib/C/include/mach/vm_region.h", lib_C_include_mach_vm_region_h, sizeof lib_C_include_mach_vm_region_h - 1},
    {"lib/C/include/mach/vm_statistics.h", lib_C_include_mach_vm_statistics_h, sizeof lib_C_include_mach_vm_statistics_h - 1},
    {"lib/C/include/mach/vm_sync.h", lib_C_include_mach_vm_sync_h, sizeof lib_C_include_mach_vm_sync_h - 1},
    {"lib/C/include/mach/vm_types.h", lib_C_include_mach_vm_types_h, sizeof lib_C_include_mach_vm_types_h - 1},
    {"lib/C/include/mach-o/dyld.h", lib_C_include_mach_o_dyld_h, sizeof lib_C_include_mach_o_dyld_h - 1},
    {"lib/C/include/mach-o/fat.h", lib_C_include_mach_o_fat_h, sizeof lib_C_include_mach_o_fat_h - 1},
    {"lib/C/include/mach-o/getsect.h", lib_C_include_mach_o_getsect_h, sizeof lib_C_include_mach_o_getsect_h - 1},
    {"lib/C/include/mach-o/ldsyms.h", lib_C_include_mach_o_ldsyms_h, sizeof lib_C_include_mach_o_ldsyms_h - 1},
    {"lib/C/include/mach-o/loader.h", lib_C_include_mach_o_loader_h, sizeof lib_C_include_mach_o_loader_h - 1},
    {"lib/C/include/mach-o/nlist.h", lib_C_include_mach_o_nlist_h, sizeof lib_C_include_mach_o_nlist_h - 1},
    {"lib/C/include/machine/endian.h", lib_C_include_machine_endian_h, sizeof lib_C_include_machine_endian_h - 1},
    {"lib/C/include/malloc/malloc.h", lib_C_include_malloc_malloc_h, sizeof lib_C_include_malloc_malloc_h - 1},
    {"lib/C/include/net/ethernet.h", lib_C_include_net_ethernet_h, sizeof lib_C_include_net_ethernet_h - 1},
    {"lib/C/include/net/if.h", lib_C_include_net_if_h, sizeof lib_C_include_net_if_h - 1},
    {"lib/C/include/net/if_dl.h", lib_C_include_net_if_dl_h, sizeof lib_C_include_net_if_dl_h - 1},
    {"lib/C/include/net/if_types.h", lib_C_include_net_if_types_h, sizeof lib_C_include_net_if_types_h - 1},
    {"lib/C/include/netinet/icmp6.h", lib_C_include_netinet_icmp6_h, sizeof lib_C_include_netinet_icmp6_h - 1},
    {"lib/C/include/netinet/in.h", lib_C_include_netinet_in_h, sizeof lib_C_include_netinet_in_h - 1},
    {"lib/C/include/netinet/in_systm.h", lib_C_include_netinet_in_systm_h, sizeof lib_C_include_netinet_in_systm_h - 1},
    {"lib/C/include/netinet/ip.h", lib_C_include_netinet_ip_h, sizeof lib_C_include_netinet_ip_h - 1},
    {"lib/C/include/netinet/ip6.h", lib_C_include_netinet_ip6_h, sizeof lib_C_include_netinet_ip6_h - 1},
    {"lib/C/include/netinet/ip_icmp.h", lib_C_include_netinet_ip_icmp_h, sizeof lib_C_include_netinet_ip_icmp_h - 1},
    {"lib/C/include/netinet/tcp.h", lib_C_include_netinet_tcp_h, sizeof lib_C_include_netinet_tcp_h - 1},
    {"lib/C/include/netinet/udp.h", lib_C_include_netinet_udp_h, sizeof lib_C_include_netinet_udp_h - 1},
    {"lib/C/include/os/availability.h", lib_C_include_os_availability_h, sizeof lib_C_include_os_availability_h - 1},
    {"lib/C/include/os/base.h", lib_C_include_os_base_h, sizeof lib_C_include_os_base_h - 1},
    {"lib/C/include/os/clock.h", lib_C_include_os_clock_h, sizeof lib_C_include_os_clock_h - 1},
    {"lib/C/include/os/lock.h", lib_C_include_os_lock_h, sizeof lib_C_include_os_lock_h - 1},
    {"lib/C/include/os/os_sync_wait_on_address.h", lib_C_include_os_os_sync_wait_on_address_h, sizeof lib_C_include_os_os_sync_wait_on_address_h - 1},
    {"lib/C/include/os/overflow.h", lib_C_include_os_overflow_h, sizeof lib_C_include_os_overflow_h - 1},
    {"lib/C/include/os/proc.h", lib_C_include_os_proc_h, sizeof lib_C_include_os_proc_h - 1},
    {"lib/C/include/pthread/introspection.h", lib_C_include_pthread_introspection_h, sizeof lib_C_include_pthread_introspection_h - 1},
    {"lib/C/include/pthread/pthread.h", lib_C_include_pthread_pthread_h, sizeof lib_C_include_pthread_pthread_h - 1},
    {"lib/C/include/pthread/qos.h", lib_C_include_pthread_qos_h, sizeof lib_C_include_pthread_qos_h - 1},
    {"lib/C/include/pthread/sched.h", lib_C_include_pthread_sched_h, sizeof lib_C_include_pthread_sched_h - 1},
    {"lib/C/include/pthread/stack_np.h", lib_C_include_pthread_stack_np_h, sizeof lib_C_include_pthread_stack_np_h - 1},
    {"lib/C/include/sys/_threads.h", lib_C_include_sys__threads_h, sizeof lib_C_include_sys__threads_h - 1},
    {"lib/C/include/sys/appleapiopts.h", lib_C_include_sys_appleapiopts_h, sizeof lib_C_include_sys_appleapiopts_h - 1},
    {"lib/C/include/sys/cdefs.h", lib_C_include_sys_cdefs_h, sizeof lib_C_include_sys_cdefs_h - 1},
    {"lib/C/include/sys/clonefile.h", lib_C_include_sys_clonefile_h, sizeof lib_C_include_sys_clonefile_h - 1},
    {"lib/C/include/sys/dirent.h", lib_C_include_sys_dirent_h, sizeof lib_C_include_sys_dirent_h - 1},
    {"lib/C/include/sys/endian.h", lib_C_include_sys_endian_h, sizeof lib_C_include_sys_endian_h - 1},
    {"lib/C/include/sys/errno.h", lib_C_include_sys_errno_h, sizeof lib_C_include_sys_errno_h - 1},
    {"lib/C/include/sys/event.h", lib_C_include_sys_event_h, sizeof lib_C_include_sys_event_h - 1},
    {"lib/C/include/sys/fcntl.h", lib_C_include_sys_fcntl_h, sizeof lib_C_include_sys_fcntl_h - 1},
    {"lib/C/include/sys/file.h", lib_C_include_sys_file_h, sizeof lib_C_include_sys_file_h - 1},
    {"lib/C/include/sys/filio.h", lib_C_include_sys_filio_h, sizeof lib_C_include_sys_filio_h - 1},
    {"lib/C/include/sys/ioccom.h", lib_C_include_sys_ioccom_h, sizeof lib_C_include_sys_ioccom_h - 1},
    {"lib/C/include/sys/ioctl.h", lib_C_include_sys_ioctl_h, sizeof lib_C_include_sys_ioctl_h - 1},
    {"lib/C/include/sys/ipc.h", lib_C_include_sys_ipc_h, sizeof lib_C_include_sys_ipc_h - 1},
    {"lib/C/include/sys/mman.h", lib_C_include_sys_mman_h, sizeof lib_C_include_sys_mman_h - 1},
    {"lib/C/include/sys/mount.h", lib_C_include_sys_mount_h, sizeof lib_C_include_sys_mount_h - 1},
    {"lib/C/include/sys/param.h", lib_C_include_sys_param_h, sizeof lib_C_include_sys_param_h - 1},
    {"lib/C/include/sys/poll.h", lib_C_include_sys_poll_h, sizeof lib_C_include_sys_poll_h - 1},
    {"lib/C/include/sys/proc.h", lib_C_include_sys_proc_h, sizeof lib_C_include_sys_proc_h - 1},
    {"lib/C/include/sys/qos.h", lib_C_include_sys_qos_h, sizeof lib_C_include_sys_qos_h - 1},
    {"lib/C/include/sys/queue.h", lib_C_include_sys_queue_h, sizeof lib_C_include_sys_queue_h - 1},
    {"lib/C/include/sys/resource.h", lib_C_include_sys_resource_h, sizeof lib_C_include_sys_resource_h - 1},
    {"lib/C/include/sys/select.h", lib_C_include_sys_select_h, sizeof lib_C_include_sys_select_h - 1},
    {"lib/C/include/sys/sem.h", lib_C_include_sys_sem_h, sizeof lib_C_include_sys_sem_h - 1},
    {"lib/C/include/sys/semaphore.h", lib_C_include_sys_semaphore_h, sizeof lib_C_include_sys_semaphore_h - 1},
    {"lib/C/include/sys/shm.h", lib_C_include_sys_shm_h, sizeof lib_C_include_sys_shm_h - 1},
    {"lib/C/include/sys/signal.h", lib_C_include_sys_signal_h, sizeof lib_C_include_sys_signal_h - 1},
    {"lib/C/include/sys/socket.h", lib_C_include_sys_socket_h, sizeof lib_C_include_sys_socket_h - 1},
    {"lib/C/include/sys/sockio.h", lib_C_include_sys_sockio_h, sizeof lib_C_include_sys_sockio_h - 1},
    {"lib/C/include/sys/spawn.h", lib_C_include_sys_spawn_h, sizeof lib_C_include_sys_spawn_h - 1},
    {"lib/C/include/sys/stat.h", lib_C_include_sys_stat_h, sizeof lib_C_include_sys_stat_h - 1},
    {"lib/C/include/sys/statvfs.h", lib_C_include_sys_statvfs_h, sizeof lib_C_include_sys_statvfs_h - 1},
    {"lib/C/include/sys/sysctl.h", lib_C_include_sys_sysctl_h, sizeof lib_C_include_sys_sysctl_h - 1},
    {"lib/C/include/sys/syslimits.h", lib_C_include_sys_syslimits_h, sizeof lib_C_include_sys_syslimits_h - 1},
    {"lib/C/include/sys/syslog.h", lib_C_include_sys_syslog_h, sizeof lib_C_include_sys_syslog_h - 1},
    {"lib/C/include/sys/termios.h", lib_C_include_sys_termios_h, sizeof lib_C_include_sys_termios_h - 1},
    {"lib/C/include/sys/time.h", lib_C_include_sys_time_h, sizeof lib_C_include_sys_time_h - 1},
    {"lib/C/include/sys/timeb.h", lib_C_include_sys_timeb_h, sizeof lib_C_include_sys_timeb_h - 1},
    {"lib/C/include/sys/times.h", lib_C_include_sys_times_h, sizeof lib_C_include_sys_times_h - 1},
    {"lib/C/include/sys/ttycom.h", lib_C_include_sys_ttycom_h, sizeof lib_C_include_sys_ttycom_h - 1},
    {"lib/C/include/sys/types.h", lib_C_include_sys_types_h, sizeof lib_C_include_sys_types_h - 1},
    {"lib/C/include/sys/ucred.h", lib_C_include_sys_ucred_h, sizeof lib_C_include_sys_ucred_h - 1},
    {"lib/C/include/sys/uio.h", lib_C_include_sys_uio_h, sizeof lib_C_include_sys_uio_h - 1},
    {"lib/C/include/sys/un.h", lib_C_include_sys_un_h, sizeof lib_C_include_sys_un_h - 1},
    {"lib/C/include/sys/unistd.h", lib_C_include_sys_unistd_h, sizeof lib_C_include_sys_unistd_h - 1},
    {"lib/C/include/sys/utsname.h", lib_C_include_sys_utsname_h, sizeof lib_C_include_sys_utsname_h - 1},
    {"lib/C/include/sys/vsock.h", lib_C_include_sys_vsock_h, sizeof lib_C_include_sys_vsock_h - 1},
    {"lib/C/include/sys/wait.h", lib_C_include_sys_wait_h, sizeof lib_C_include_sys_wait_h - 1},
    {"lib/C/include/sys/xattr.h", lib_C_include_sys_xattr_h, sizeof lib_C_include_sys_xattr_h - 1},
    {"lib/C/include/uuid/uuid.h", lib_C_include_uuid_uuid_h, sizeof lib_C_include_uuid_uuid_h - 1},
    {"lib/C/src/apple.c", lib_C_src_apple_c, sizeof lib_C_src_apple_c - 1},
    {"lib/C/src/crypto.c", lib_C_src_crypto_c, sizeof lib_C_src_crypto_c - 1},
    {"lib/C/src/ctype.c", lib_C_src_ctype_c, sizeof lib_C_src_ctype_c - 1},
    {"lib/C/src/file.h", lib_C_src_file_h, sizeof lib_C_src_file_h - 1},
    {"lib/C/src/format.c", lib_C_src_format_c, sizeof lib_C_src_format_c - 1},
    {"lib/C/src/fts.c", lib_C_src_fts_c, sizeof lib_C_src_fts_c - 1},
    {"lib/C/src/kernel.c", lib_C_src_kernel_c, sizeof lib_C_src_kernel_c - 1},
    {"lib/C/src/kernel.h", lib_C_src_kernel_h, sizeof lib_C_src_kernel_h - 1},
    {"lib/C/src/math.c", lib_C_src_math_c, sizeof lib_C_src_math_c - 1},
    {"lib/C/src/memory.c", lib_C_src_memory_c, sizeof lib_C_src_memory_c - 1},
    {"lib/C/src/native.h", lib_C_src_native_h, sizeof lib_C_src_native_h - 1},
    {"lib/C/src/number.c", lib_C_src_number_c, sizeof lib_C_src_number_c - 1},
    {"lib/C/src/ports.c", lib_C_src_ports_c, sizeof lib_C_src_ports_c - 1},
    {"lib/C/src/signal.c", lib_C_src_signal_c, sizeof lib_C_src_signal_c - 1},
    {"lib/C/src/small.c", lib_C_src_small_c, sizeof lib_C_src_small_c - 1},
    {"lib/C/src/socket.c", lib_C_src_socket_c, sizeof lib_C_src_socket_c - 1},
    {"lib/C/src/sqlite3.c.z", lib_C_src_sqlite3_c_z, sizeof lib_C_src_sqlite3_c_z - 1},
    {"lib/C/src/start.c", lib_C_src_start_c, sizeof lib_C_src_start_c - 1},
    {"lib/C/src/stdio.c", lib_C_src_stdio_c, sizeof lib_C_src_stdio_c - 1},
    {"lib/C/src/string.c", lib_C_src_string_c, sizeof lib_C_src_string_c - 1},
    {"lib/C/src/system.c", lib_C_src_system_c, sizeof lib_C_src_system_c - 1},
    {"lib/C/src/thread.c", lib_C_src_thread_c, sizeof lib_C_src_thread_c - 1},
    {"lib/C/src/time.c", lib_C_src_time_c, sizeof lib_C_src_time_c - 1},
    {"lib/C/src/waiting.h", lib_C_src_waiting_h, sizeof lib_C_src_waiting_h - 1},
    {"lib/C/src/wchar.c", lib_C_src_wchar_c, sizeof lib_C_src_wchar_c - 1},
    {"lib/C/src/wide.c", lib_C_src_wide_c, sizeof lib_C_src_wide_c - 1},
    {"lib/C/src/zlib.c.z", lib_C_src_zlib_c_z, sizeof lib_C_src_zlib_c_z - 1},
    {"lib/C/src/sys/random.h", lib_C_src_sys_random_h, sizeof lib_C_src_sys_random_h - 1},
    {"lib/C/src/sys/syscall.h", lib_C_src_sys_syscall_h, sizeof lib_C_src_sys_syscall_h - 1},
    {"lib/Combine/Combine.swift", lib_Combine_Combine_swift, sizeof lib_Combine_Combine_swift - 1},
    {"lib/Combine/Joins.swift", lib_Combine_Joins_swift, sizeof lib_Combine_Joins_swift - 1},
    {"lib/Combine/Known.swift", lib_Combine_Known_swift, sizeof lib_Combine_Known_swift - 1},
    {"lib/Combine/OfFoundation.swift", lib_Combine_OfFoundation_swift, sizeof lib_Combine_OfFoundation_swift - 1},
    {"lib/Combine/Sources.swift", lib_Combine_Sources_swift, sizeof lib_Combine_Sources_swift - 1},
    {"lib/Combine/Steps.swift", lib_Combine_Steps_swift, sizeof lib_Combine_Steps_swift - 1},
    {"lib/Combine/Subjects.swift", lib_Combine_Subjects_swift, sizeof lib_Combine_Subjects_swift - 1},
    {"lib/Combine/Times.swift", lib_Combine_Times_swift, sizeof lib_Combine_Times_swift - 1},
    {"lib/CommonCrypto/CommonCrypto.swift", lib_CommonCrypto_CommonCrypto_swift, sizeof lib_CommonCrypto_CommonCrypto_swift - 1},
    {"lib/Compression/Compression.swift", lib_Compression_Compression_swift, sizeof lib_Compression_Compression_swift - 1},
    {"lib/CoreFoundation/CoreFoundation.swift", lib_CoreFoundation_CoreFoundation_swift, sizeof lib_CoreFoundation_CoreFoundation_swift - 1},
    {"lib/Crypto/Crypto.swift", lib_Crypto_Crypto_swift, sizeof lib_Crypto_Crypto_swift - 1},
    {"lib/CryptoKit/Ciphers.swift", lib_CryptoKit_Ciphers_swift, sizeof lib_CryptoKit_Ciphers_swift - 1},
    {"lib/CryptoKit/Curves.swift", lib_CryptoKit_Curves_swift, sizeof lib_CryptoKit_Curves_swift - 1},
    {"lib/CryptoKit/DSA.swift", lib_CryptoKit_DSA_swift, sizeof lib_CryptoKit_DSA_swift - 1},
    {"lib/CryptoKit/Enclave.swift", lib_CryptoKit_Enclave_swift, sizeof lib_CryptoKit_Enclave_swift - 1},
    {"lib/CryptoKit/HPKE.swift", lib_CryptoKit_HPKE_swift, sizeof lib_CryptoKit_HPKE_swift - 1},
    {"lib/CryptoKit/Hashes.swift", lib_CryptoKit_Hashes_swift, sizeof lib_CryptoKit_Hashes_swift - 1},
    {"lib/CryptoKit/KEM.swift", lib_CryptoKit_KEM_swift, sizeof lib_CryptoKit_KEM_swift - 1},
    {"lib/CryptoKit/Spans.swift", lib_CryptoKit_Spans_swift, sizeof lib_CryptoKit_Spans_swift - 1},
    {"lib/Darwin/Apple.swift", lib_Darwin_Apple_swift, sizeof lib_Darwin_Apple_swift - 1},
    {"lib/Darwin/Constants.swift", lib_Darwin_Constants_swift, sizeof lib_Darwin_Constants_swift - 1},
    {"lib/Darwin/Darwin.swift", lib_Darwin_Darwin_swift, sizeof lib_Darwin_Darwin_swift - 1},
    {"lib/Darwin/Errors.swift", lib_Darwin_Errors_swift, sizeof lib_Darwin_Errors_swift - 1},
    {"lib/Darwin/Events.swift", lib_Darwin_Events_swift, sizeof lib_Darwin_Events_swift - 1},
    {"lib/Darwin/Files.swift", lib_Darwin_Files_swift, sizeof lib_Darwin_Files_swift - 1},
    {"lib/Darwin/Folders.swift", lib_Darwin_Folders_swift, sizeof lib_Darwin_Folders_swift - 1},
    {"lib/Darwin/Memory.swift", lib_Darwin_Memory_swift, sizeof lib_Darwin_Memory_swift - 1},
    {"lib/Darwin/Messages.swift", lib_Darwin_Messages_swift, sizeof lib_Darwin_Messages_swift - 1},
    {"lib/Darwin/Numbers.swift", lib_Darwin_Numbers_swift, sizeof lib_Darwin_Numbers_swift - 1},
    {"lib/Darwin/Options.swift", lib_Darwin_Options_swift, sizeof lib_Darwin_Options_swift - 1},
    {"lib/Darwin/Sockets.swift", lib_Darwin_Sockets_swift, sizeof lib_Darwin_Sockets_swift - 1},
    {"lib/Darwin/Texts.swift", lib_Darwin_Texts_swift, sizeof lib_Darwin_Texts_swift - 1},
    {"lib/Darwin/Threads.swift", lib_Darwin_Threads_swift, sizeof lib_Darwin_Threads_swift - 1},
    {"lib/Darwin/Time.swift", lib_Darwin_Time_swift, sizeof lib_Darwin_Time_swift - 1},
    {"lib/Darwin/Types.swift", lib_Darwin_Types_swift, sizeof lib_Darwin_Types_swift - 1},
    {"lib/Dispatch/Data.swift", lib_Dispatch_Data_swift, sizeof lib_Dispatch_Data_swift - 1},
    {"lib/Dispatch/Queue.swift", lib_Dispatch_Queue_swift, sizeof lib_Dispatch_Queue_swift - 1},
    {"lib/Dispatch/Time.swift", lib_Dispatch_Time_swift, sizeof lib_Dispatch_Time_swift - 1},
    {"lib/Foundation/AccessControl.swift", lib_Foundation_AccessControl_swift, sizeof lib_Foundation_AccessControl_swift - 1},
    {"lib/Foundation/AlmanacTables.swift", lib_Foundation_AlmanacTables_swift, sizeof lib_Foundation_AlmanacTables_swift - 1},
    {"lib/Foundation/Almanacs.swift", lib_Foundation_Almanacs_swift, sizeof lib_Foundation_Almanacs_swift - 1},
    {"lib/Foundation/Associated.swift", lib_Foundation_Associated_swift, sizeof lib_Foundation_Associated_swift - 1},
    {"lib/Foundation/AsyncText.swift", lib_Foundation_AsyncText_swift, sizeof lib_Foundation_AsyncText_swift - 1},
    {"lib/Foundation/AttributeObjects.swift", lib_Foundation_AttributeObjects_swift, sizeof lib_Foundation_AttributeObjects_swift - 1},
    {"lib/Foundation/AttributeScopes.swift", lib_Foundation_AttributeScopes_swift, sizeof lib_Foundation_AttributeScopes_swift - 1},
    {"lib/Foundation/AttributeValues.swift", lib_Foundation_AttributeValues_swift, sizeof lib_Foundation_AttributeValues_swift - 1},
    {"lib/Foundation/AttributedMore.swift", lib_Foundation_AttributedMore_swift, sizeof lib_Foundation_AttributedMore_swift - 1},
    {"lib/Foundation/AttributedRanges.swift", lib_Foundation_AttributedRanges_swift, sizeof lib_Foundation_AttributedRanges_swift - 1},
    {"lib/Foundation/AttributedString.swift", lib_Foundation_AttributedString_swift, sizeof lib_Foundation_AttributedString_swift - 1},
    {"lib/Foundation/AttributedStyles.swift", lib_Foundation_AttributedStyles_swift, sizeof lib_Foundation_AttributedStyles_swift - 1},
    {"lib/Foundation/Bridge.swift", lib_Foundation_Bridge_swift, sizeof lib_Foundation_Bridge_swift - 1},
    {"lib/Foundation/Bundle.swift", lib_Foundation_Bundle_swift, sizeof lib_Foundation_Bundle_swift - 1},
    {"lib/Foundation/CFCollections.swift", lib_Foundation_CFCollections_swift, sizeof lib_Foundation_CFCollections_swift - 1},
    {"lib/Foundation/CFErrors.swift", lib_Foundation_CFErrors_swift, sizeof lib_Foundation_CFErrors_swift - 1},
    {"lib/Foundation/CFFiles.swift", lib_Foundation_CFFiles_swift, sizeof lib_Foundation_CFFiles_swift - 1},
    {"lib/Foundation/CFHosts.swift", lib_Foundation_CFHosts_swift, sizeof lib_Foundation_CFHosts_swift - 1},
    {"lib/Foundation/CFNames.swift", lib_Foundation_CFNames_swift, sizeof lib_Foundation_CFNames_swift - 1},
    {"lib/Foundation/CFNetServices.swift", lib_Foundation_CFNetServices_swift, sizeof lib_Foundation_CFNetServices_swift - 1},
    {"lib/Foundation/CFParts.swift", lib_Foundation_CFParts_swift, sizeof lib_Foundation_CFParts_swift - 1},
    {"lib/Foundation/CFPorts.swift", lib_Foundation_CFPorts_swift, sizeof lib_Foundation_CFPorts_swift - 1},
    {"lib/Foundation/CFSockets.swift", lib_Foundation_CFSockets_swift, sizeof lib_Foundation_CFSockets_swift - 1},
    {"lib/Foundation/CFStreams.swift", lib_Foundation_CFStreams_swift, sizeof lib_Foundation_CFStreams_swift - 1},
    {"lib/Foundation/CFTexts.swift", lib_Foundation_CFTexts_swift, sizeof lib_Foundation_CFTexts_swift - 1},
    {"lib/Foundation/CFTimes.swift", lib_Foundation_CFTimes_swift, sizeof lib_Foundation_CFTimes_swift - 1},
    {"lib/Foundation/Calendar.swift", lib_Foundation_Calendar_swift, sizeof lib_Foundation_Calendar_swift - 1},
    {"lib/Foundation/CalendarSearch.swift", lib_Foundation_CalendarSearch_swift, sizeof lib_Foundation_CalendarSearch_swift - 1},
    {"lib/Foundation/CharacterSet.swift", lib_Foundation_CharacterSet_swift, sizeof lib_Foundation_CharacterSet_swift - 1},
    {"lib/Foundation/Coder.swift", lib_Foundation_Coder_swift, sizeof lib_Foundation_Coder_swift - 1},
    {"lib/Foundation/CoderMore.swift", lib_Foundation_CoderMore_swift, sizeof lib_Foundation_CoderMore_swift - 1},
    {"lib/Foundation/CodingConfiguration.swift", lib_Foundation_CodingConfiguration_swift, sizeof lib_Foundation_CodingConfiguration_swift - 1},
    {"lib/Foundation/Collections.swift", lib_Foundation_Collections_swift, sizeof lib_Foundation_Collections_swift - 1},
    {"lib/Foundation/CollectionsMore.swift", lib_Foundation_CollectionsMore_swift, sizeof lib_Foundation_CollectionsMore_swift - 1},
    {"lib/Foundation/ComponentStyles.swift", lib_Foundation_ComponentStyles_swift, sizeof lib_Foundation_ComponentStyles_swift - 1},
    {"lib/Foundation/ComponentsStyle.swift", lib_Foundation_ComponentsStyle_swift, sizeof lib_Foundation_ComponentsStyle_swift - 1},
    {"lib/Foundation/Compressed.swift", lib_Foundation_Compressed_swift, sizeof lib_Foundation_Compressed_swift - 1},
    {"lib/Foundation/Concepts.swift", lib_Foundation_Concepts_swift, sizeof lib_Foundation_Concepts_swift - 1},
    {"lib/Foundation/Connections.swift", lib_Foundation_Connections_swift, sizeof lib_Foundation_Connections_swift - 1},
    {"lib/Foundation/Constants.swift", lib_Foundation_Constants_swift, sizeof lib_Foundation_Constants_swift - 1},
    {"lib/Foundation/CoreFoundation.swift", lib_Foundation_CoreFoundation_swift, sizeof lib_Foundation_CoreFoundation_swift - 1},
    {"lib/Foundation/Credentials.swift", lib_Foundation_Credentials_swift, sizeof lib_Foundation_Credentials_swift - 1},
    {"lib/Foundation/Data.swift", lib_Foundation_Data_swift, sizeof lib_Foundation_Data_swift - 1},
    {"lib/Foundation/DataDetector.swift", lib_Foundation_DataDetector_swift, sizeof lib_Foundation_DataDetector_swift - 1},
    {"lib/Foundation/Date.swift", lib_Foundation_Date_swift, sizeof lib_Foundation_Date_swift - 1},
    {"lib/Foundation/DateComponentsFormatter.swift", lib_Foundation_DateComponentsFormatter_swift, sizeof lib_Foundation_DateComponentsFormatter_swift - 1},
    {"lib/Foundation/DateEastern.swift", lib_Foundation_DateEastern_swift, sizeof lib_Foundation_DateEastern_swift - 1},
    {"lib/Foundation/DateFinder.swift", lib_Foundation_DateFinder_swift, sizeof lib_Foundation_DateFinder_swift - 1},
    {"lib/Foundation/DateFormatter.swift", lib_Foundation_DateFormatter_swift, sizeof lib_Foundation_DateFormatter_swift - 1},
    {"lib/Foundation/DateIntervals.swift", lib_Foundation_DateIntervals_swift, sizeof lib_Foundation_DateIntervals_swift - 1},
    {"lib/Foundation/DatePattern.swift", lib_Foundation_DatePattern_swift, sizeof lib_Foundation_DatePattern_swift - 1},
    {"lib/Foundation/DateStyle.swift", lib_Foundation_DateStyle_swift, sizeof lib_Foundation_DateStyle_swift - 1},
    {"lib/Foundation/DateTongues.swift", lib_Foundation_DateTongues_swift, sizeof lib_Foundation_DateTongues_swift - 1},
    {"lib/Foundation/Decimal.swift", lib_Foundation_Decimal_swift, sizeof lib_Foundation_Decimal_swift - 1},
    {"lib/Foundation/DiscreteFormatStyle.swift", lib_Foundation_DiscreteFormatStyle_swift, sizeof lib_Foundation_DiscreteFormatStyle_swift - 1},
    {"lib/Foundation/DispatchData.swift", lib_Foundation_DispatchData_swift, sizeof lib_Foundation_DispatchData_swift - 1},
    {"lib/Foundation/ErrorCodes.swift", lib_Foundation_ErrorCodes_swift, sizeof lib_Foundation_ErrorCodes_swift - 1},
    {"lib/Foundation/ErrorNames.swift", lib_Foundation_ErrorNames_swift, sizeof lib_Foundation_ErrorNames_swift - 1},
    {"lib/Foundation/Errors.swift", lib_Foundation_Errors_swift, sizeof lib_Foundation_Errors_swift - 1},
    {"lib/Foundation/Exceptions.swift", lib_Foundation_Exceptions_swift, sizeof lib_Foundation_Exceptions_swift - 1},
    {"lib/Foundation/Export.swift", lib_Foundation_Export_swift, sizeof lib_Foundation_Export_swift - 1},
    {"lib/Foundation/Extensions.swift", lib_Foundation_Extensions_swift, sizeof lib_Foundation_Extensions_swift - 1},
    {"lib/Foundation/FileManager.swift", lib_Foundation_FileManager_swift, sizeof lib_Foundation_FileManager_swift - 1},
    {"lib/Foundation/FileWrapper.swift", lib_Foundation_FileWrapper_swift, sizeof lib_Foundation_FileWrapper_swift - 1},
    {"lib/Foundation/Files.swift", lib_Foundation_Files_swift, sizeof lib_Foundation_Files_swift - 1},
    {"lib/Foundation/FilesShared.swift", lib_Foundation_FilesShared_swift, sizeof lib_Foundation_FilesShared_swift - 1},
    {"lib/Foundation/FormatStyle.swift", lib_Foundation_FormatStyle_swift, sizeof lib_Foundation_FormatStyle_swift - 1},
    {"lib/Foundation/Geometry.swift", lib_Foundation_Geometry_swift, sizeof lib_Foundation_Geometry_swift - 1},
    {"lib/Foundation/Grammar.swift", lib_Foundation_Grammar_swift, sizeof lib_Foundation_Grammar_swift - 1},
    {"lib/Foundation/HTTP2.swift", lib_Foundation_HTTP2_swift, sizeof lib_Foundation_HTTP2_swift - 1},
    {"lib/Foundation/HTTPMessages.swift", lib_Foundation_HTTPMessages_swift, sizeof lib_Foundation_HTTPMessages_swift - 1},
    {"lib/Foundation/ItemProvider.swift", lib_Foundation_ItemProvider_swift, sizeof lib_Foundation_ItemProvider_swift - 1},
    {"lib/Foundation/JSON5.swift", lib_Foundation_JSON5_swift, sizeof lib_Foundation_JSON5_swift - 1},
    {"lib/Foundation/JSONCoders.swift", lib_Foundation_JSONCoders_swift, sizeof lib_Foundation_JSONCoders_swift - 1},
    {"lib/Foundation/JSONText.swift", lib_Foundation_JSONText_swift, sizeof lib_Foundation_JSONText_swift - 1},
    {"lib/Foundation/Keychain.swift", lib_Foundation_Keychain_swift, sizeof lib_Foundation_Keychain_swift - 1},
    {"lib/Foundation/KeychainNames.swift", lib_Foundation_KeychainNames_swift, sizeof lib_Foundation_KeychainNames_swift - 1},
    {"lib/Foundation/Keys.swift", lib_Foundation_Keys_swift, sizeof lib_Foundation_Keys_swift - 1},
    {"lib/Foundation/Kinds.swift", lib_Foundation_Kinds_swift, sizeof lib_Foundation_Kinds_swift - 1},
    {"lib/Foundation/Languages.swift", lib_Foundation_Languages_swift, sizeof lib_Foundation_Languages_swift - 1},
    {"lib/Foundation/Linguistic.swift", lib_Foundation_Linguistic_swift, sizeof lib_Foundation_Linguistic_swift - 1},
    {"lib/Foundation/Loading.swift", lib_Foundation_Loading_swift, sizeof lib_Foundation_Loading_swift - 1},
    {"lib/Foundation/Locale.swift", lib_Foundation_Locale_swift, sizeof lib_Foundation_Locale_swift - 1},
    {"lib/Foundation/LocaleNames.swift", lib_Foundation_LocaleNames_swift, sizeof lib_Foundation_LocaleNames_swift - 1},
    {"lib/Foundation/LocaleText.swift", lib_Foundation_LocaleText_swift, sizeof lib_Foundation_LocaleText_swift - 1},
    {"lib/Foundation/Markdown.swift", lib_Foundation_Markdown_swift, sizeof lib_Foundation_Markdown_swift - 1},
    {"lib/Foundation/Measurement.swift", lib_Foundation_Measurement_swift, sizeof lib_Foundation_Measurement_swift - 1},
    {"lib/Foundation/MeasurementFormatter.swift", lib_Foundation_MeasurementFormatter_swift, sizeof lib_Foundation_MeasurementFormatter_swift - 1},
    {"lib/Foundation/MeasurementStyle.swift", lib_Foundation_MeasurementStyle_swift, sizeof lib_Foundation_MeasurementStyle_swift - 1},
    {"lib/Foundation/Members.swift", lib_Foundation_Members_swift, sizeof lib_Foundation_Members_swift - 1},
    {"lib/Foundation/Messages.swift", lib_Foundation_Messages_swift, sizeof lib_Foundation_Messages_swift - 1},
    {"lib/Foundation/MessagesKnown.swift", lib_Foundation_MessagesKnown_swift, sizeof lib_Foundation_MessagesKnown_swift - 1},
    {"lib/Foundation/Mirrors.swift", lib_Foundation_Mirrors_swift, sizeof lib_Foundation_Mirrors_swift - 1},
    {"lib/Foundation/More.swift", lib_Foundation_More_swift, sizeof lib_Foundation_More_swift - 1},
    {"lib/Foundation/NSAttributedString.swift", lib_Foundation_NSAttributedString_swift, sizeof lib_Foundation_NSAttributedString_swift - 1},
    {"lib/Foundation/NSString.swift", lib_Foundation_NSString_swift, sizeof lib_Foundation_NSString_swift - 1},
    {"lib/Foundation/Neighbours.swift", lib_Foundation_Neighbours_swift, sizeof lib_Foundation_Neighbours_swift - 1},
    {"lib/Foundation/NetServices.swift", lib_Foundation_NetServices_swift, sizeof lib_Foundation_NetServices_swift - 1},
    {"lib/Foundation/Notifications.swift", lib_Foundation_Notifications_swift, sizeof lib_Foundation_Notifications_swift - 1},
    {"lib/Foundation/NumberFormatter.swift", lib_Foundation_NumberFormatter_swift, sizeof lib_Foundation_NumberFormatter_swift - 1},
    {"lib/Foundation/NumberText.swift", lib_Foundation_NumberText_swift, sizeof lib_Foundation_NumberText_swift - 1},
    {"lib/Foundation/NumberWords.swift", lib_Foundation_NumberWords_swift, sizeof lib_Foundation_NumberWords_swift - 1},
    {"lib/Foundation/NumbersRead.swift", lib_Foundation_NumbersRead_swift, sizeof lib_Foundation_NumbersRead_swift - 1},
    {"lib/Foundation/Objects.swift", lib_Foundation_Objects_swift, sizeof lib_Foundation_Objects_swift - 1},
    {"lib/Foundation/Old.swift", lib_Foundation_Old_swift, sizeof lib_Foundation_Old_swift - 1},
    {"lib/Foundation/OnDemand.swift", lib_Foundation_OnDemand_swift, sizeof lib_Foundation_OnDemand_swift - 1},
    {"lib/Foundation/Operation.swift", lib_Foundation_Operation_swift, sizeof lib_Foundation_Operation_swift - 1},
    {"lib/Foundation/PKCS12.swift", lib_Foundation_PKCS12_swift, sizeof lib_Foundation_PKCS12_swift - 1},
    {"lib/Foundation/Paths.swift", lib_Foundation_Paths_swift, sizeof lib_Foundation_Paths_swift - 1},
    {"lib/Foundation/Permissions.swift", lib_Foundation_Permissions_swift, sizeof lib_Foundation_Permissions_swift - 1},
    {"lib/Foundation/PersonNames.swift", lib_Foundation_PersonNames_swift, sizeof lib_Foundation_PersonNames_swift - 1},
    {"lib/Foundation/PlaceFinder.swift", lib_Foundation_PlaceFinder_swift, sizeof lib_Foundation_PlaceFinder_swift - 1},
    {"lib/Foundation/Places.swift", lib_Foundation_Places_swift, sizeof lib_Foundation_Places_swift - 1},
    {"lib/Foundation/PlainPages.swift", lib_Foundation_PlainPages_swift, sizeof lib_Foundation_PlainPages_swift - 1},
    {"lib/Foundation/Ports.swift", lib_Foundation_Ports_swift, sizeof lib_Foundation_Ports_swift - 1},
    {"lib/Foundation/Predicate.swift", lib_Foundation_Predicate_swift, sizeof lib_Foundation_Predicate_swift - 1},
    {"lib/Foundation/PredicateCoding.swift", lib_Foundation_PredicateCoding_swift, sizeof lib_Foundation_PredicateCoding_swift - 1},
    {"lib/Foundation/PredicateExpressions.swift", lib_Foundation_PredicateExpressions_swift, sizeof lib_Foundation_PredicateExpressions_swift - 1},
    {"lib/Foundation/Predicates.swift", lib_Foundation_Predicates_swift, sizeof lib_Foundation_Predicates_swift - 1},
    {"lib/Foundation/Process.swift", lib_Foundation_Process_swift, sizeof lib_Foundation_Process_swift - 1},
    {"lib/Foundation/Progress.swift", lib_Foundation_Progress_swift, sizeof lib_Foundation_Progress_swift - 1},
    {"lib/Foundation/ProgressManager.swift", lib_Foundation_ProgressManager_swift, sizeof lib_Foundation_ProgressManager_swift - 1},
    {"lib/Foundation/PropertyList.swift", lib_Foundation_PropertyList_swift, sizeof lib_Foundation_PropertyList_swift - 1},
    {"lib/Foundation/PropertyListCoders.swift", lib_Foundation_PropertyListCoders_swift, sizeof lib_Foundation_PropertyListCoders_swift - 1},
    {"lib/Foundation/Proxies.swift", lib_Foundation_Proxies_swift, sizeof lib_Foundation_Proxies_swift - 1},
    {"lib/Foundation/Ranges.swift", lib_Foundation_Ranges_swift, sizeof lib_Foundation_Ranges_swift - 1},
    {"lib/Foundation/RecurrenceRule.swift", lib_Foundation_RecurrenceRule_swift, sizeof lib_Foundation_RecurrenceRule_swift - 1},
    {"lib/Foundation/RegexParts.swift", lib_Foundation_RegexParts_swift, sizeof lib_Foundation_RegexParts_swift - 1},
    {"lib/Foundation/RegularExpression.swift", lib_Foundation_RegularExpression_swift, sizeof lib_Foundation_RegularExpression_swift - 1},
    {"lib/Foundation/Requests.swift", lib_Foundation_Requests_swift, sizeof lib_Foundation_Requests_swift - 1},
    {"lib/Foundation/RunLoop.swift", lib_Foundation_RunLoop_swift, sizeof lib_Foundation_RunLoop_swift - 1},
    {"lib/Foundation/Runtime.swift", lib_Foundation_Runtime_swift, sizeof lib_Foundation_Runtime_swift - 1},
    {"lib/Foundation/Scanner.swift", lib_Foundation_Scanner_swift, sizeof lib_Foundation_Scanner_swift - 1},
    {"lib/Foundation/SecKeys.swift", lib_Foundation_SecKeys_swift, sizeof lib_Foundation_SecKeys_swift - 1},
    {"lib/Foundation/SecNumbers.swift", lib_Foundation_SecNumbers_swift, sizeof lib_Foundation_SecNumbers_swift - 1},
    {"lib/Foundation/SecTexts.swift", lib_Foundation_SecTexts_swift, sizeof lib_Foundation_SecTexts_swift - 1},
    {"lib/Foundation/Seldom.swift", lib_Foundation_Seldom_swift, sizeof lib_Foundation_Seldom_swift - 1},
    {"lib/Foundation/Sharing.swift", lib_Foundation_Sharing_swift, sizeof lib_Foundation_Sharing_swift - 1},
    {"lib/Foundation/Snapshots.swift", lib_Foundation_Snapshots_swift, sizeof lib_Foundation_Snapshots_swift - 1},
    {"lib/Foundation/SocketStreams.swift", lib_Foundation_SocketStreams_swift, sizeof lib_Foundation_SocketStreams_swift - 1},
    {"lib/Foundation/Sockets.swift", lib_Foundation_Sockets_swift, sizeof lib_Foundation_Sockets_swift - 1},
    {"lib/Foundation/Sorting.swift", lib_Foundation_Sorting_swift, sizeof lib_Foundation_Sorting_swift - 1},
    {"lib/Foundation/Streams.swift", lib_Foundation_Streams_swift, sizeof lib_Foundation_Streams_swift - 1},
    {"lib/Foundation/StringEncoding.swift", lib_Foundation_StringEncoding_swift, sizeof lib_Foundation_StringEncoding_swift - 1},
    {"lib/Foundation/StringFormat.swift", lib_Foundation_StringFormat_swift, sizeof lib_Foundation_StringFormat_swift - 1},
    {"lib/Foundation/StringMore.swift", lib_Foundation_StringMore_swift, sizeof lib_Foundation_StringMore_swift - 1},
    {"lib/Foundation/StringSearch.swift", lib_Foundation_StringSearch_swift, sizeof lib_Foundation_StringSearch_swift - 1},
    {"lib/Foundation/StringSought.swift", lib_Foundation_StringSought_swift, sizeof lib_Foundation_StringSought_swift - 1},
    {"lib/Foundation/SystemWords.swift", lib_Foundation_SystemWords_swift, sizeof lib_Foundation_SystemWords_swift - 1},
    {"lib/Foundation/TextCheckingResults.swift", lib_Foundation_TextCheckingResults_swift, sizeof lib_Foundation_TextCheckingResults_swift - 1},
    {"lib/Foundation/TextPieces.swift", lib_Foundation_TextPieces_swift, sizeof lib_Foundation_TextPieces_swift - 1},
    {"lib/Foundation/Thread.swift", lib_Foundation_Thread_swift, sizeof lib_Foundation_Thread_swift - 1},
    {"lib/Foundation/TimeZone.swift", lib_Foundation_TimeZone_swift, sizeof lib_Foundation_TimeZone_swift - 1},
    {"lib/Foundation/Tongues.swift", lib_Foundation_Tongues_swift, sizeof lib_Foundation_Tongues_swift - 1},
    {"lib/Foundation/Transforms.swift", lib_Foundation_Transforms_swift, sizeof lib_Foundation_Transforms_swift - 1},
    {"lib/Foundation/Truncating.swift", lib_Foundation_Truncating_swift, sizeof lib_Foundation_Truncating_swift - 1},
    {"lib/Foundation/Trust.swift", lib_Foundation_Trust_swift, sizeof lib_Foundation_Trust_swift - 1},
    {"lib/Foundation/URL.swift", lib_Foundation_URL_swift, sizeof lib_Foundation_URL_swift - 1},
    {"lib/Foundation/URLCache.swift", lib_Foundation_URLCache_swift, sizeof lib_Foundation_URLCache_swift - 1},
    {"lib/Foundation/URLConnection.swift", lib_Foundation_URLConnection_swift, sizeof lib_Foundation_URLConnection_swift - 1},
    {"lib/Foundation/URLMore.swift", lib_Foundation_URLMore_swift, sizeof lib_Foundation_URLMore_swift - 1},
    {"lib/Foundation/URLParts.swift", lib_Foundation_URLParts_swift, sizeof lib_Foundation_URLParts_swift - 1},
    {"lib/Foundation/URLProtocol.swift", lib_Foundation_URLProtocol_swift, sizeof lib_Foundation_URLProtocol_swift - 1},
    {"lib/Foundation/URLResource.swift", lib_Foundation_URLResource_swift, sizeof lib_Foundation_URLResource_swift - 1},
    {"lib/Foundation/URLSession.swift", lib_Foundation_URLSession_swift, sizeof lib_Foundation_URLSession_swift - 1},
    {"lib/Foundation/URLStyle.swift", lib_Foundation_URLStyle_swift, sizeof lib_Foundation_URLStyle_swift - 1},
    {"lib/Foundation/URLTemplate.swift", lib_Foundation_URLTemplate_swift, sizeof lib_Foundation_URLTemplate_swift - 1},
    {"lib/Foundation/UUID.swift", lib_Foundation_UUID_swift, sizeof lib_Foundation_UUID_swift - 1},
    {"lib/Foundation/Ubiquitous.swift", lib_Foundation_Ubiquitous_swift, sizeof lib_Foundation_Ubiquitous_swift - 1},
    {"lib/Foundation/Units.swift", lib_Foundation_Units_swift, sizeof lib_Foundation_Units_swift - 1},
    {"lib/Foundation/UserDefaults.swift", lib_Foundation_UserDefaults_swift, sizeof lib_Foundation_UserDefaults_swift - 1},
    {"lib/Foundation/ValueTransformer.swift", lib_Foundation_ValueTransformer_swift, sizeof lib_Foundation_ValueTransformer_swift - 1},
    {"lib/Foundation/Watching.swift", lib_Foundation_Watching_swift, sizeof lib_Foundation_Watching_swift - 1},
    {"lib/Foundation/WindowsLocales.swift", lib_Foundation_WindowsLocales_swift, sizeof lib_Foundation_WindowsLocales_swift - 1},
    {"lib/Foundation/Wording.swift", lib_Foundation_Wording_swift, sizeof lib_Foundation_Wording_swift - 1},
    {"lib/Foundation/XMLParser.swift", lib_Foundation_XMLParser_swift, sizeof lib_Foundation_XMLParser_swift - 1},
    {"lib/Foundation/XPC.swift", lib_Foundation_XPC_swift, sizeof lib_Foundation_XPC_swift - 1},
    {"lib/Native/Crypt.swift", lib_Native_Crypt_swift, sizeof lib_Native_Crypt_swift - 1},
    {"lib/Native/DER.swift", lib_Native_DER_swift, sizeof lib_Native_DER_swift - 1},
    {"lib/Native/Interfaces.swift", lib_Native_Interfaces_swift, sizeof lib_Native_Interfaces_swift - 1},
    {"lib/Native/Keys.swift", lib_Native_Keys_swift, sizeof lib_Native_Keys_swift - 1},
    {"lib/Native/Named.swift", lib_Native_Named_swift, sizeof lib_Native_Named_swift - 1},
    {"lib/Native/Names.swift", lib_Native_Names_swift, sizeof lib_Native_Names_swift - 1},
    {"lib/Native/Secure.swift", lib_Native_Secure_swift, sizeof lib_Native_Secure_swift - 1},
    {"lib/Native/Shapes.swift", lib_Native_Shapes_swift, sizeof lib_Native_Shapes_swift - 1},
    {"lib/Native/Sockets.swift", lib_Native_Sockets_swift, sizeof lib_Native_Sockets_swift - 1},
    {"lib/Native/System.swift", lib_Native_System_swift, sizeof lib_Native_System_swift - 1},
    {"lib/Native/Unpacker.swift", lib_Native_Unpacker_swift, sizeof lib_Native_Unpacker_swift - 1},
    {"lib/Native/Unready.swift", lib_Native_Unready_swift, sizeof lib_Native_Unready_swift - 1},
    {"lib/Native/Waiting.swift", lib_Native_Waiting_swift, sizeof lib_Native_Waiting_swift - 1},
    {"lib/Native/Watching.swift", lib_Native_Watching_swift, sizeof lib_Native_Watching_swift - 1},
    {"lib/OSLog/OSLog.swift", lib_OSLog_OSLog_swift, sizeof lib_OSLog_OSLog_swift - 1},
    {"lib/ObjectiveC/ObjectiveC.swift", lib_ObjectiveC_ObjectiveC_swift, sizeof lib_ObjectiveC_ObjectiveC_swift - 1},
    {"lib/Observation/Observation.swift", lib_Observation_Observation_swift, sizeof lib_Observation_Observation_swift - 1},
    {"lib/PackageDescription/PackageDescription.swift", lib_PackageDescription_PackageDescription_swift, sizeof lib_PackageDescription_PackageDescription_swift - 1},
    {"lib/PackageDescription/Targets.swift", lib_PackageDescription_Targets_swift, sizeof lib_PackageDescription_Targets_swift - 1},
    {"lib/Regex/Engine.swift", lib_Regex_Engine_swift, sizeof lib_Regex_Engine_swift - 1},
    {"lib/Regex/Kinds.swift", lib_Regex_Kinds_swift, sizeof lib_Regex_Kinds_swift - 1},
    {"lib/Regex/Parser.swift", lib_Regex_Parser_swift, sizeof lib_Regex_Parser_swift - 1},
    {"lib/Regex/Regex.swift", lib_Regex_Regex_swift, sizeof lib_Regex_Regex_swift - 1},
    {"lib/Regex/Tree.swift", lib_Regex_Tree_swift, sizeof lib_Regex_Tree_swift - 1},
    {"lib/RegexBuilder/RegexBuilder.swift", lib_RegexBuilder_RegexBuilder_swift, sizeof lib_RegexBuilder_RegexBuilder_swift - 1},
    {"lib/Swift/Array.swift", lib_Swift_Array_swift, sizeof lib_Swift_Array_swift - 1},
    {"lib/Swift/Codable.swift", lib_Swift_Codable_swift, sizeof lib_Swift_Codable_swift - 1},
    {"lib/Swift/Collection.swift", lib_Swift_Collection_swift, sizeof lib_Swift_Collection_swift - 1},
    {"lib/Swift/Concurrency.swift", lib_Swift_Concurrency_swift, sizeof lib_Swift_Concurrency_swift - 1},
    {"lib/Swift/ContiguousArray.swift", lib_Swift_ContiguousArray_swift, sizeof lib_Swift_ContiguousArray_swift - 1},
    {"lib/Swift/Core.swift", lib_Swift_Core_swift, sizeof lib_Swift_Core_swift - 1},
    {"lib/Swift/Dictionary.swift", lib_Swift_Dictionary_swift, sizeof lib_Swift_Dictionary_swift - 1},
    {"lib/Swift/Differences.swift", lib_Swift_Differences_swift, sizeof lib_Swift_Differences_swift - 1},
    {"lib/Swift/Floats.swift", lib_Swift_Floats_swift, sizeof lib_Swift_Floats_swift - 1},
    {"lib/Swift/InlineArray.swift", lib_Swift_InlineArray_swift, sizeof lib_Swift_InlineArray_swift - 1},
    {"lib/Swift/Integers.swift", lib_Swift_Integers_swift, sizeof lib_Swift_Integers_swift - 1},
    {"lib/Swift/KeyPath.swift", lib_Swift_KeyPath_swift, sizeof lib_Swift_KeyPath_swift - 1},
    {"lib/Swift/Lazy.swift", lib_Swift_Lazy_swift, sizeof lib_Swift_Lazy_swift - 1},
    {"lib/Swift/Memory.swift", lib_Swift_Memory_swift, sizeof lib_Swift_Memory_swift - 1},
    {"lib/Swift/Metadata.swift", lib_Swift_Metadata_swift, sizeof lib_Swift_Metadata_swift - 1},
    {"lib/Swift/Numbers.swift", lib_Swift_Numbers_swift, sizeof lib_Swift_Numbers_swift - 1},
    {"lib/Swift/Optional.swift", lib_Swift_Optional_swift, sizeof lib_Swift_Optional_swift - 1},
    {"lib/Swift/Output.swift", lib_Swift_Output_swift, sizeof lib_Swift_Output_swift - 1},
    {"lib/Swift/Pointers.swift", lib_Swift_Pointers_swift, sizeof lib_Swift_Pointers_swift - 1},
    {"lib/Swift/Range.swift", lib_Swift_Range_swift, sizeof lib_Swift_Range_swift - 1},
    {"lib/Swift/RangeSets.swift", lib_Swift_RangeSets_swift, sizeof lib_Swift_RangeSets_swift - 1},
    {"lib/Swift/ScalarNames.swift", lib_Swift_ScalarNames_swift, sizeof lib_Swift_ScalarNames_swift - 1},
    {"lib/Swift/Sequence.swift", lib_Swift_Sequence_swift, sizeof lib_Swift_Sequence_swift - 1},
    {"lib/Swift/Span.swift", lib_Swift_Span_swift, sizeof lib_Swift_Span_swift - 1},
    {"lib/Swift/StaticBigInt.swift", lib_Swift_StaticBigInt_swift, sizeof lib_Swift_StaticBigInt_swift - 1},
    {"lib/Swift/String.swift", lib_Swift_String_swift, sizeof lib_Swift_String_swift - 1},
    {"lib/Swift/Unicode.swift", lib_Swift_Unicode_swift, sizeof lib_Swift_Unicode_swift - 1},
    {"lib/Swift/Vectors.swift", lib_Swift_Vectors_swift, sizeof lib_Swift_Vectors_swift - 1},
    {"lib/Swift/Views.swift", lib_Swift_Views_swift, sizeof lib_Swift_Views_swift - 1},
    {"lib/Swift/Wide.swift", lib_Swift_Wide_swift, sizeof lib_Swift_Wide_swift - 1},
    {"lib/Synchronization/Atomic.swift", lib_Synchronization_Atomic_swift, sizeof lib_Synchronization_Atomic_swift - 1},
    {"lib/Synchronization/Mutex.swift", lib_Synchronization_Mutex_swift, sizeof lib_Synchronization_Mutex_swift - 1},
    {"lib/Synchronization/Values.swift", lib_Synchronization_Values_swift, sizeof lib_Synchronization_Values_swift - 1},
    {"lib/__C/Streams.swift", lib___C_Streams_swift, sizeof lib___C_Streams_swift - 1},
    {"lib/os/LogText.swift", lib_os_LogText_swift, sizeof lib_os_LogText_swift - 1},
    {"lib/os/os.swift", lib_os_os_swift, sizeof lib_os_os_swift - 1},
    {"lib/simd/Functions.swift", lib_simd_Functions_swift, sizeof lib_simd_Functions_swift - 1},
    {"lib/simd/Lengths.swift", lib_simd_Lengths_swift, sizeof lib_simd_Lengths_swift - 1},
    {"lib/simd/Matrices.swift", lib_simd_Matrices_swift, sizeof lib_simd_Matrices_swift - 1},
    {"lib/simd/Names.swift", lib_simd_Names_swift, sizeof lib_simd_Names_swift - 1},
    {"lib/simd/Quaternions.swift", lib_simd_Quaternions_swift, sizeof lib_simd_Quaternions_swift - 1},
    {"modules/ARKit/ARKit.swift", modules_ARKit_ARKit_swift, sizeof modules_ARKit_ARKit_swift - 1},
    {"modules/AVFAudio/AVFAudio.swift", modules_AVFAudio_AVFAudio_swift, sizeof modules_AVFAudio_AVFAudio_swift - 1},
    {"modules/AVFAudio/Effects.swift", modules_AVFAudio_Effects_swift, sizeof modules_AVFAudio_Effects_swift - 1},
    {"modules/AVFAudio/Engine.swift", modules_AVFAudio_Engine_swift, sizeof modules_AVFAudio_Engine_swift - 1},
    {"modules/AVFAudio/Files.swift", modules_AVFAudio_Files_swift, sizeof modules_AVFAudio_Files_swift - 1},
    {"modules/AVFAudio/Films.swift", modules_AVFAudio_Films_swift, sizeof modules_AVFAudio_Films_swift - 1},
    {"modules/AVFAudio/Notes.swift", modules_AVFAudio_Notes_swift, sizeof modules_AVFAudio_Notes_swift - 1},
    {"modules/AVFAudio/Session.swift", modules_AVFAudio_Session_swift, sizeof modules_AVFAudio_Session_swift - 1},
    {"modules/AVFAudio/Tapes.swift", modules_AVFAudio_Tapes_swift, sizeof modules_AVFAudio_Tapes_swift - 1},
    {"modules/AVFAudio/Voices.swift", modules_AVFAudio_Voices_swift, sizeof modules_AVFAudio_Voices_swift - 1},
    {"modules/AVFoundation/AVFoundation.swift", modules_AVFoundation_AVFoundation_swift, sizeof modules_AVFoundation_AVFoundation_swift - 1},
    {"modules/AVFoundation/Capture.swift", modules_AVFoundation_Capture_swift, sizeof modules_AVFoundation_Capture_swift - 1},
    {"modules/AVFoundation/Films.swift", modules_AVFoundation_Films_swift, sizeof modules_AVFoundation_Films_swift - 1},
    {"modules/AVFoundation/Player.swift", modules_AVFoundation_Player_swift, sizeof modules_AVFoundation_Player_swift - 1},
    {"modules/AVKit/AVKit.swift", modules_AVKit_AVKit_swift, sizeof modules_AVKit_AVKit_swift - 1},
    {"modules/Accelerate/Lines.swift", modules_Accelerate_Lines_swift, sizeof modules_Accelerate_Lines_swift - 1},
    {"modules/Accelerate/Numbers.swift", modules_Accelerate_Numbers_swift, sizeof modules_Accelerate_Numbers_swift - 1},
    {"modules/Accelerate/Pictures.swift", modules_Accelerate_Pictures_swift, sizeof modules_Accelerate_Pictures_swift - 1},
    {"modules/Accelerate/Waves.swift", modules_Accelerate_Waves_swift, sizeof modules_Accelerate_Waves_swift - 1},
    {"modules/Accessibility/Accessibility.swift", modules_Accessibility_Accessibility_swift, sizeof modules_Accessibility_Accessibility_swift - 1},
    {"modules/Accessibility/Braille.swift", modules_Accessibility_Braille_swift, sizeof modules_Accessibility_Braille_swift - 1},
    {"modules/Accessibility/Charts.swift", modules_Accessibility_Charts_swift, sizeof modules_Accessibility_Charts_swift - 1},
    {"modules/Accessibility/Content.swift", modules_Accessibility_Content_swift, sizeof modules_Accessibility_Content_swift - 1},
    {"modules/Accessibility/Technologies.swift", modules_Accessibility_Technologies_swift, sizeof modules_Accessibility_Technologies_swift - 1},
    {"modules/AccessorySetupKit/AccessorySetupKit.swift", modules_AccessorySetupKit_AccessorySetupKit_swift, sizeof modules_AccessorySetupKit_AccessorySetupKit_swift - 1},
    {"modules/Accounts/Accounts.swift", modules_Accounts_Accounts_swift, sizeof modules_Accounts_Accounts_swift - 1},
    {"modules/ActivityKit/Activities.swift", modules_ActivityKit_Activities_swift, sizeof modules_ActivityKit_Activities_swift - 1},
    {"modules/AdAttributionKit/AdAttributionKit.swift", modules_AdAttributionKit_AdAttributionKit_swift, sizeof modules_AdAttributionKit_AdAttributionKit_swift - 1},
    {"modules/AdServices/AdServices.swift", modules_AdServices_AdServices_swift, sizeof modules_AdServices_AdServices_swift - 1},
    {"modules/AdSupport/AdSupport.swift", modules_AdSupport_AdSupport_swift, sizeof modules_AdSupport_AdSupport_swift - 1},
    {"modules/AlarmKit/AlarmKit.swift", modules_AlarmKit_AlarmKit_swift, sizeof modules_AlarmKit_AlarmKit_swift - 1},
    {"modules/AppClip/AppClip.swift", modules_AppClip_AppClip_swift, sizeof modules_AppClip_AppClip_swift - 1},
    {"modules/AppIntents/Entities.swift", modules_AppIntents_Entities_swift, sizeof modules_AppIntents_Entities_swift - 1},
    {"modules/AppIntents/Intents.swift", modules_AppIntents_Intents_swift, sizeof modules_AppIntents_Intents_swift - 1},
    {"modules/AppIntents/Summaries.swift", modules_AppIntents_Summaries_swift, sizeof modules_AppIntents_Summaries_swift - 1},
    {"modules/AppIntents/Views.swift", modules_AppIntents_Views_swift, sizeof modules_AppIntents_Views_swift - 1},
    {"modules/AppIntents/Words.swift", modules_AppIntents_Words_swift, sizeof modules_AppIntents_Words_swift - 1},
    {"modules/AppTrackingTransparency/AppTrackingTransparency.swift", modules_AppTrackingTransparency_AppTrackingTransparency_swift, sizeof modules_AppTrackingTransparency_AppTrackingTransparency_swift - 1},
    {"modules/AudioToolbox/AudioToolbox.swift", modules_AudioToolbox_AudioToolbox_swift, sizeof modules_AudioToolbox_AudioToolbox_swift - 1},
    {"modules/AudioToolbox/Sounds.swift", modules_AudioToolbox_Sounds_swift, sizeof modules_AudioToolbox_Sounds_swift - 1},
    {"modules/AuthenticationServices/Accounts.swift", modules_AuthenticationServices_Accounts_swift, sizeof modules_AuthenticationServices_Accounts_swift - 1},
    {"modules/AuthenticationServices/Authorization.swift", modules_AuthenticationServices_Authorization_swift, sizeof modules_AuthenticationServices_Authorization_swift - 1},
    {"modules/AuthenticationServices/Exchange.swift", modules_AuthenticationServices_Exchange_swift, sizeof modules_AuthenticationServices_Exchange_swift - 1},
    {"modules/AuthenticationServices/Providers.swift", modules_AuthenticationServices_Providers_swift, sizeof modules_AuthenticationServices_Providers_swift - 1},
    {"modules/AuthenticationServices/PublicKeys.swift", modules_AuthenticationServices_PublicKeys_swift, sizeof modules_AuthenticationServices_PublicKeys_swift - 1},
    {"modules/AuthenticationServices/Views.swift", modules_AuthenticationServices_Views_swift, sizeof modules_AuthenticationServices_Views_swift - 1},
    {"modules/BackgroundTasks/BackgroundTasks.swift", modules_BackgroundTasks_BackgroundTasks_swift, sizeof modules_BackgroundTasks_BackgroundTasks_swift - 1},
    {"modules/CFNetwork/CFNetwork.swift", modules_CFNetwork_CFNetwork_swift, sizeof modules_CFNetwork_CFNetwork_swift - 1},
    {"modules/CallKit/CallKit.swift", modules_CallKit_CallKit_swift, sizeof modules_CallKit_CallKit_swift - 1},
    {"modules/CarPlay/CarPlay.swift", modules_CarPlay_CarPlay_swift, sizeof modules_CarPlay_CarPlay_swift - 1},
    {"modules/Charts/Axis.swift", modules_Charts_Axis_swift, sizeof modules_Charts_Axis_swift - 1},
    {"modules/Charts/Chart.swift", modules_Charts_Chart_swift, sizeof modules_Charts_Chart_swift - 1},
    {"modules/Charts/Content.swift", modules_Charts_Content_swift, sizeof modules_Charts_Content_swift - 1},
    {"modules/Charts/Curves.swift", modules_Charts_Curves_swift, sizeof modules_Charts_Curves_swift - 1},
    {"modules/Charts/Marks.swift", modules_Charts_Marks_swift, sizeof modules_Charts_Marks_swift - 1},
    {"modules/Charts/Measures.swift", modules_Charts_Measures_swift, sizeof modules_Charts_Measures_swift - 1},
    {"modules/Charts/Places.swift", modules_Charts_Places_swift, sizeof modules_Charts_Places_swift - 1},
    {"modules/Charts/Plots.swift", modules_Charts_Plots_swift, sizeof modules_Charts_Plots_swift - 1},
    {"modules/Charts/Plottable.swift", modules_Charts_Plottable_swift, sizeof modules_Charts_Plottable_swift - 1},
    {"modules/Charts/Proxy.swift", modules_Charts_Proxy_swift, sizeof modules_Charts_Proxy_swift - 1},
    {"modules/Charts/Scales.swift", modules_Charts_Scales_swift, sizeof modules_Charts_Scales_swift - 1},
    {"modules/Charts/Solved.swift", modules_Charts_Solved_swift, sizeof modules_Charts_Solved_swift - 1},
    {"modules/Charts/Space.swift", modules_Charts_Space_swift, sizeof modules_Charts_Space_swift - 1},
    {"modules/Charts/Symbols.swift", modules_Charts_Symbols_swift, sizeof modules_Charts_Symbols_swift - 1},
    {"modules/Charts/Ticks.swift", modules_Charts_Ticks_swift, sizeof modules_Charts_Ticks_swift - 1},
    {"modules/ClassKit/ClassKit.swift", modules_ClassKit_ClassKit_swift, sizeof modules_ClassKit_ClassKit_swift - 1},
    {"modules/CloudKit/Databases.swift", modules_CloudKit_Databases_swift, sizeof modules_CloudKit_Databases_swift - 1},
    {"modules/CloudKit/Records.swift", modules_CloudKit_Records_swift, sizeof modules_CloudKit_Records_swift - 1},
    {"modules/CloudKit/Sharing.swift", modules_CloudKit_Sharing_swift, sizeof modules_CloudKit_Sharing_swift - 1},
    {"modules/CloudKit/Sync.swift", modules_CloudKit_Sync_swift, sizeof modules_CloudKit_Sync_swift - 1},
    {"modules/Contacts/Contact.swift", modules_Contacts_Contact_swift, sizeof modules_Contacts_Contact_swift - 1},
    {"modules/Contacts/History.swift", modules_Contacts_History_swift, sizeof modules_Contacts_History_swift - 1},
    {"modules/Contacts/Kin.swift", modules_Contacts_Kin_swift, sizeof modules_Contacts_Kin_swift - 1},
    {"modules/Contacts/Store.swift", modules_Contacts_Store_swift, sizeof modules_Contacts_Store_swift - 1},
    {"modules/ContactsUI/ContactsUI.swift", modules_ContactsUI_ContactsUI_swift, sizeof modules_ContactsUI_ContactsUI_swift - 1},
    {"modules/CoreAudio/CoreAudio.swift", modules_CoreAudio_CoreAudio_swift, sizeof modules_CoreAudio_CoreAudio_swift - 1},
    {"modules/CoreAudioKit/CoreAudioKit.swift", modules_CoreAudioKit_CoreAudioKit_swift, sizeof modules_CoreAudioKit_CoreAudioKit_swift - 1},
    {"modules/CoreAudioTypes/CoreAudioTypes.swift", modules_CoreAudioTypes_CoreAudioTypes_swift, sizeof modules_CoreAudioTypes_CoreAudioTypes_swift - 1},
    {"modules/CoreBluetooth/CoreBluetooth.swift", modules_CoreBluetooth_CoreBluetooth_swift, sizeof modules_CoreBluetooth_CoreBluetooth_swift - 1},
    {"modules/CoreData/Batch.swift", modules_CoreData_Batch_swift, sizeof modules_CoreData_Batch_swift - 1},
    {"modules/CoreData/Context.swift", modules_CoreData_Context_swift, sizeof modules_CoreData_Context_swift - 1},
    {"modules/CoreData/Controller.swift", modules_CoreData_Controller_swift, sizeof modules_CoreData_Controller_swift - 1},
    {"modules/CoreData/Coordinator.swift", modules_CoreData_Coordinator_swift, sizeof modules_CoreData_Coordinator_swift - 1},
    {"modules/CoreData/Errors.swift", modules_CoreData_Errors_swift, sizeof modules_CoreData_Errors_swift - 1},
    {"modules/CoreData/Fetch.swift", modules_CoreData_Fetch_swift, sizeof modules_CoreData_Fetch_swift - 1},
    {"modules/CoreData/File.swift", modules_CoreData_File_swift, sizeof modules_CoreData_File_swift - 1},
    {"modules/CoreData/Inquiry.swift", modules_CoreData_Inquiry_swift, sizeof modules_CoreData_Inquiry_swift - 1},
    {"modules/CoreData/Managed.swift", modules_CoreData_Managed_swift, sizeof modules_CoreData_Managed_swift - 1},
    {"modules/CoreData/Mapping.swift", modules_CoreData_Mapping_swift, sizeof modules_CoreData_Mapping_swift - 1},
    {"modules/CoreData/Merge.swift", modules_CoreData_Merge_swift, sizeof modules_CoreData_Merge_swift - 1},
    {"modules/CoreData/Messages.swift", modules_CoreData_Messages_swift, sizeof modules_CoreData_Messages_swift - 1},
    {"modules/CoreData/Migration.swift", modules_CoreData_Migration_swift, sizeof modules_CoreData_Migration_swift - 1},
    {"modules/CoreData/Model.swift", modules_CoreData_Model_swift, sizeof modules_CoreData_Model_swift - 1},
    {"modules/CoreData/ModelFile.swift", modules_CoreData_ModelFile_swift, sizeof modules_CoreData_ModelFile_swift - 1},
    {"modules/CoreData/Object.swift", modules_CoreData_Object_swift, sizeof modules_CoreData_Object_swift - 1},
    {"modules/CoreData/Older.swift", modules_CoreData_Older_swift, sizeof modules_CoreData_Older_swift - 1},
    {"modules/CoreData/Own.swift", modules_CoreData_Own_swift, sizeof modules_CoreData_Own_swift - 1},
    {"modules/CoreData/Question.swift", modules_CoreData_Question_swift, sizeof modules_CoreData_Question_swift - 1},
    {"modules/CoreData/Shelf.swift", modules_CoreData_Shelf_swift, sizeof modules_CoreData_Shelf_swift - 1},
    {"modules/CoreData/Turning.swift", modules_CoreData_Turning_swift, sizeof modules_CoreData_Turning_swift - 1},
    {"modules/CoreData/Values.swift", modules_CoreData_Values_swift, sizeof modules_CoreData_Values_swift - 1},
    {"modules/CoreData/Written.swift", modules_CoreData_Written_swift, sizeof modules_CoreData_Written_swift - 1},
    {"modules/CoreGraphics/Color.swift", modules_CoreGraphics_Color_swift, sizeof modules_CoreGraphics_Color_swift - 1},
    {"modules/CoreGraphics/Context.swift", modules_CoreGraphics_Context_swift, sizeof modules_CoreGraphics_Context_swift - 1},
    {"modules/CoreGraphics/Corners.swift", modules_CoreGraphics_Corners_swift, sizeof modules_CoreGraphics_Corners_swift - 1},
    {"modules/CoreGraphics/DisplayList.swift", modules_CoreGraphics_DisplayList_swift, sizeof modules_CoreGraphics_DisplayList_swift - 1},
    {"modules/CoreGraphics/Fax.swift", modules_CoreGraphics_Fax_swift, sizeof modules_CoreGraphics_Fax_swift - 1},
    {"modules/CoreGraphics/Fonts.swift", modules_CoreGraphics_Fonts_swift, sizeof modules_CoreGraphics_Fonts_swift - 1},
    {"modules/CoreGraphics/Heic.swift", modules_CoreGraphics_Heic_swift, sizeof modules_CoreGraphics_Heic_swift - 1},
    {"modules/CoreGraphics/Image.swift", modules_CoreGraphics_Image_swift, sizeof modules_CoreGraphics_Image_swift - 1},
    {"modules/CoreGraphics/Inks.swift", modules_CoreGraphics_Inks_swift, sizeof modules_CoreGraphics_Inks_swift - 1},
    {"modules/CoreGraphics/Kinds.swift", modules_CoreGraphics_Kinds_swift, sizeof modules_CoreGraphics_Kinds_swift - 1},
    {"modules/CoreGraphics/Layer.swift", modules_CoreGraphics_Layer_swift, sizeof modules_CoreGraphics_Layer_swift - 1},
    {"modules/CoreGraphics/Names.swift", modules_CoreGraphics_Names_swift, sizeof modules_CoreGraphics_Names_swift - 1},
    {"modules/CoreGraphics/OldFont.swift", modules_CoreGraphics_OldFont_swift, sizeof modules_CoreGraphics_OldFont_swift - 1},
    {"modules/CoreGraphics/PDFColor.swift", modules_CoreGraphics_PDFColor_swift, sizeof modules_CoreGraphics_PDFColor_swift - 1},
    {"modules/CoreGraphics/PDFDrawing.swift", modules_CoreGraphics_PDFDrawing_swift, sizeof modules_CoreGraphics_PDFDrawing_swift - 1},
    {"modules/CoreGraphics/PDFFile.swift", modules_CoreGraphics_PDFFile_swift, sizeof modules_CoreGraphics_PDFFile_swift - 1},
    {"modules/CoreGraphics/PDFFont.swift", modules_CoreGraphics_PDFFont_swift, sizeof modules_CoreGraphics_PDFFont_swift - 1},
    {"modules/CoreGraphics/PDFKey.swift", modules_CoreGraphics_PDFKey_swift, sizeof modules_CoreGraphics_PDFKey_swift - 1},
    {"modules/CoreGraphics/PDFKeys.swift", modules_CoreGraphics_PDFKeys_swift, sizeof modules_CoreGraphics_PDFKeys_swift - 1},
    {"modules/CoreGraphics/PDFNames.swift", modules_CoreGraphics_PDFNames_swift, sizeof modules_CoreGraphics_PDFNames_swift - 1},
    {"modules/CoreGraphics/PDFPages.swift", modules_CoreGraphics_PDFPages_swift, sizeof modules_CoreGraphics_PDFPages_swift - 1},
    {"modules/CoreGraphics/PDFPicture.swift", modules_CoreGraphics_PDFPicture_swift, sizeof modules_CoreGraphics_PDFPicture_swift - 1},
    {"modules/CoreGraphics/PDFWriting.swift", modules_CoreGraphics_PDFWriting_swift, sizeof modules_CoreGraphics_PDFWriting_swift - 1},
    {"modules/CoreGraphics/Painter.swift", modules_CoreGraphics_Painter_swift, sizeof modules_CoreGraphics_Painter_swift - 1},
    {"modules/CoreGraphics/Path.swift", modules_CoreGraphics_Path_swift, sizeof modules_CoreGraphics_Path_swift - 1},
    {"modules/CoreGraphics/PictureFile.swift", modules_CoreGraphics_PictureFile_swift, sizeof modules_CoreGraphics_PictureFile_swift - 1},
    {"modules/CoreGraphics/Pixels.swift", modules_CoreGraphics_Pixels_swift, sizeof modules_CoreGraphics_Pixels_swift - 1},
    {"modules/CoreGraphics/PlainWords.swift", modules_CoreGraphics_PlainWords_swift, sizeof modules_CoreGraphics_PlainWords_swift - 1},
    {"modules/CoreGraphics/Regions.swift", modules_CoreGraphics_Regions_swift, sizeof modules_CoreGraphics_Regions_swift - 1},
    {"modules/CoreGraphics/Shading.swift", modules_CoreGraphics_Shading_swift, sizeof modules_CoreGraphics_Shading_swift - 1},
    {"modules/CoreHaptics/CoreHaptics.swift", modules_CoreHaptics_CoreHaptics_swift, sizeof modules_CoreHaptics_CoreHaptics_swift - 1},
    {"modules/CoreImage/Blurs.swift", modules_CoreImage_Blurs_swift, sizeof modules_CoreImage_Blurs_swift - 1},
    {"modules/CoreImage/BuiltIns.swift", modules_CoreImage_BuiltIns_swift, sizeof modules_CoreImage_BuiltIns_swift - 1},
    {"modules/CoreImage/Codes.swift", modules_CoreImage_Codes_swift, sizeof modules_CoreImage_Codes_swift - 1},
    {"modules/CoreImage/Context.swift", modules_CoreImage_Context_swift, sizeof modules_CoreImage_Context_swift - 1},
    {"modules/CoreImage/Descriptors.swift", modules_CoreImage_Descriptors_swift, sizeof modules_CoreImage_Descriptors_swift - 1},
    {"modules/CoreImage/Filter.swift", modules_CoreImage_Filter_swift, sizeof modules_CoreImage_Filter_swift - 1},
    {"modules/CoreImage/Image.swift", modules_CoreImage_Image_swift, sizeof modules_CoreImage_Image_swift - 1},
    {"modules/CoreImage/Kit.swift", modules_CoreImage_Kit_swift, sizeof modules_CoreImage_Kit_swift - 1},
    {"modules/CoreImage/Looks.swift", modules_CoreImage_Looks_swift, sizeof modules_CoreImage_Looks_swift - 1},
    {"modules/CoreImage/Makers.swift", modules_CoreImage_Makers_swift, sizeof modules_CoreImage_Makers_swift - 1},
    {"modules/CoreImage/Names.swift", modules_CoreImage_Names_swift, sizeof modules_CoreImage_Names_swift - 1},
    {"modules/CoreImage/Pieces.swift", modules_CoreImage_Pieces_swift, sizeof modules_CoreImage_Pieces_swift - 1},
    {"modules/CoreImage/Shapes.swift", modules_CoreImage_Shapes_swift, sizeof modules_CoreImage_Shapes_swift - 1},
    {"modules/CoreImage/Table.swift", modules_CoreImage_Table_swift, sizeof modules_CoreImage_Table_swift - 1},
    {"modules/CoreImage/Values.swift", modules_CoreImage_Values_swift, sizeof modules_CoreImage_Values_swift - 1},
    {"modules/CoreLocation/Live.swift", modules_CoreLocation_Live_swift, sizeof modules_CoreLocation_Live_swift - 1},
    {"modules/CoreLocation/Manager.swift", modules_CoreLocation_Manager_swift, sizeof modules_CoreLocation_Manager_swift - 1},
    {"modules/CoreLocation/Values.swift", modules_CoreLocation_Values_swift, sizeof modules_CoreLocation_Values_swift - 1},
    {"modules/CoreLocationUI/CoreLocationUI.swift", modules_CoreLocationUI_CoreLocationUI_swift, sizeof modules_CoreLocationUI_CoreLocationUI_swift - 1},
    {"modules/CoreMIDI/CoreMIDI.swift", modules_CoreMIDI_CoreMIDI_swift, sizeof modules_CoreMIDI_CoreMIDI_swift - 1},
    {"modules/CoreML/Arrays.swift", modules_CoreML_Arrays_swift, sizeof modules_CoreML_Arrays_swift - 1},
    {"modules/CoreML/Descriptions.swift", modules_CoreML_Descriptions_swift, sizeof modules_CoreML_Descriptions_swift - 1},
    {"modules/CoreML/Model.swift", modules_CoreML_Model_swift, sizeof modules_CoreML_Model_swift - 1},
    {"modules/CoreML/Network.swift", modules_CoreML_Network_swift, sizeof modules_CoreML_Network_swift - 1},
    {"modules/CoreML/Runs.swift", modules_CoreML_Runs_swift, sizeof modules_CoreML_Runs_swift - 1},
    {"modules/CoreML/Values.swift", modules_CoreML_Values_swift, sizeof modules_CoreML_Values_swift - 1},
    {"modules/CoreMedia/Blocks.swift", modules_CoreMedia_Blocks_swift, sizeof modules_CoreMedia_Blocks_swift - 1},
    {"modules/CoreMedia/Clocks.swift", modules_CoreMedia_Clocks_swift, sizeof modules_CoreMedia_Clocks_swift - 1},
    {"modules/CoreMedia/Constants.swift", modules_CoreMedia_Constants_swift, sizeof modules_CoreMedia_Constants_swift - 1},
    {"modules/CoreMedia/Formats.swift", modules_CoreMedia_Formats_swift, sizeof modules_CoreMedia_Formats_swift - 1},
    {"modules/CoreMedia/Metadata.swift", modules_CoreMedia_Metadata_swift, sizeof modules_CoreMedia_Metadata_swift - 1},
    {"modules/CoreMedia/Queues.swift", modules_CoreMedia_Queues_swift, sizeof modules_CoreMedia_Queues_swift - 1},
    {"modules/CoreMedia/Samples.swift", modules_CoreMedia_Samples_swift, sizeof modules_CoreMedia_Samples_swift - 1},
    {"modules/CoreMedia/Tags.swift", modules_CoreMedia_Tags_swift, sizeof modules_CoreMedia_Tags_swift - 1},
    {"modules/CoreMedia/Times.swift", modules_CoreMedia_Times_swift, sizeof modules_CoreMedia_Times_swift - 1},
    {"modules/CoreMotion/CoreMotion.swift", modules_CoreMotion_CoreMotion_swift, sizeof modules_CoreMotion_CoreMotion_swift - 1},
    {"modules/CoreNFC/CoreNFC.swift", modules_CoreNFC_CoreNFC_swift, sizeof modules_CoreNFC_CoreNFC_swift - 1},
    {"modules/CoreServices/CoreServices.swift", modules_CoreServices_CoreServices_swift, sizeof modules_CoreServices_CoreServices_swift - 1},
    {"modules/CoreSpotlight/Index.swift", modules_CoreSpotlight_Index_swift, sizeof modules_CoreSpotlight_Index_swift - 1},
    {"modules/CoreSpotlight/Items.swift", modules_CoreSpotlight_Items_swift, sizeof modules_CoreSpotlight_Items_swift - 1},
    {"modules/CoreSpotlight/Query.swift", modules_CoreSpotlight_Query_swift, sizeof modules_CoreSpotlight_Query_swift - 1},
    {"modules/CoreTelephony/CoreTelephony.swift", modules_CoreTelephony_CoreTelephony_swift, sizeof modules_CoreTelephony_CoreTelephony_swift - 1},
    {"modules/CoreText/Beside.swift", modules_CoreText_Beside_swift, sizeof modules_CoreText_Beside_swift - 1},
    {"modules/CoreText/Breaks.swift", modules_CoreText_Breaks_swift, sizeof modules_CoreText_Breaks_swift - 1},
    {"modules/CoreText/Collections.swift", modules_CoreText_Collections_swift, sizeof modules_CoreText_Collections_swift - 1},
    {"modules/CoreText/CoreText.swift", modules_CoreText_CoreText_swift, sizeof modules_CoreText_CoreText_swift - 1},
    {"modules/CoreText/Cut.swift", modules_CoreText_Cut_swift, sizeof modules_CoreText_Cut_swift - 1},
    {"modules/CoreText/Designs.swift", modules_CoreText_Designs_swift, sizeof modules_CoreText_Designs_swift - 1},
    {"modules/CoreText/Drawing.swift", modules_CoreText_Drawing_swift, sizeof modules_CoreText_Drawing_swift - 1},
    {"modules/CoreText/FaceTables.swift", modules_CoreText_FaceTables_swift, sizeof modules_CoreText_FaceTables_swift - 1},
    {"modules/CoreText/Faces.swift", modules_CoreText_Faces_swift, sizeof modules_CoreText_Faces_swift - 1},
    {"modules/CoreText/Features.swift", modules_CoreText_Features_swift, sizeof modules_CoreText_Features_swift - 1},
    {"modules/CoreText/Font.swift", modules_CoreText_Font_swift, sizeof modules_CoreText_Font_swift - 1},
    {"modules/CoreText/FontTables.swift", modules_CoreText_FontTables_swift, sizeof modules_CoreText_FontTables_swift - 1},
    {"modules/CoreText/Forms.swift", modules_CoreText_Forms_swift, sizeof modules_CoreText_Forms_swift - 1},
    {"modules/CoreText/Frames.swift", modules_CoreText_Frames_swift, sizeof modules_CoreText_Frames_swift - 1},
    {"modules/CoreText/GraphicsFont.swift", modules_CoreText_GraphicsFont_swift, sizeof modules_CoreText_GraphicsFont_swift - 1},
    {"modules/CoreText/Joined.swift", modules_CoreText_Joined_swift, sizeof modules_CoreText_Joined_swift - 1},
    {"modules/CoreText/Letters.swift", modules_CoreText_Letters_swift, sizeof modules_CoreText_Letters_swift - 1},
    {"modules/CoreText/Numbers.swift", modules_CoreText_Numbers_swift, sizeof modules_CoreText_Numbers_swift - 1},
    {"modules/CoreText/Pairs.swift", modules_CoreText_Pairs_swift, sizeof modules_CoreText_Pairs_swift - 1},
    {"modules/CoreText/Ruby.swift", modules_CoreText_Ruby_swift, sizeof modules_CoreText_Ruby_swift - 1},
    {"modules/CoreText/Scripts.swift", modules_CoreText_Scripts_swift, sizeof modules_CoreText_Scripts_swift - 1},
    {"modules/CoreText/Serifs.swift", modules_CoreText_Serifs_swift, sizeof modules_CoreText_Serifs_swift - 1},
    {"modules/CoreText/Signs.swift", modules_CoreText_Signs_swift, sizeof modules_CoreText_Signs_swift - 1},
    {"modules/CoreText/Syllables.swift", modules_CoreText_Syllables_swift, sizeof modules_CoreText_Syllables_swift - 1},
    {"modules/CoreText/Systems.swift", modules_CoreText_Systems_swift, sizeof modules_CoreText_Systems_swift - 1},
    {"modules/CoreText/Tables.swift", modules_CoreText_Tables_swift, sizeof modules_CoreText_Tables_swift - 1},
    {"modules/CoreText/Ways.swift", modules_CoreText_Ways_swift, sizeof modules_CoreText_Ways_swift - 1},
    {"modules/CoreText/Widths.swift", modules_CoreText_Widths_swift, sizeof modules_CoreText_Widths_swift - 1},
    {"modules/CoreText/Writers.swift", modules_CoreText_Writers_swift, sizeof modules_CoreText_Writers_swift - 1},
    {"modules/CoreText/Written.swift", modules_CoreText_Written_swift, sizeof modules_CoreText_Written_swift - 1},
    {"modules/CoreTransferable/CoreTransferable.swift", modules_CoreTransferable_CoreTransferable_swift, sizeof modules_CoreTransferable_CoreTransferable_swift - 1},
    {"modules/CoreVideo/Colours.swift", modules_CoreVideo_Colours_swift, sizeof modules_CoreVideo_Colours_swift - 1},
    {"modules/CoreVideo/Constants.swift", modules_CoreVideo_Constants_swift, sizeof modules_CoreVideo_Constants_swift - 1},
    {"modules/CoreVideo/CoreVideo.swift", modules_CoreVideo_CoreVideo_swift, sizeof modules_CoreVideo_CoreVideo_swift - 1},
    {"modules/CoreVideo/Formats.swift", modules_CoreVideo_Formats_swift, sizeof modules_CoreVideo_Formats_swift - 1},
    {"modules/CoreVideo/Textures.swift", modules_CoreVideo_Textures_swift, sizeof modules_CoreVideo_Textures_swift - 1},
    {"modules/CoreVideo/Times.swift", modules_CoreVideo_Times_swift, sizeof modules_CoreVideo_Times_swift - 1},
    {"modules/DataDetection/DataDetection.swift", modules_DataDetection_DataDetection_swift, sizeof modules_DataDetection_DataDetection_swift - 1},
    {"modules/DeveloperToolsSupport/Resources.swift", modules_DeveloperToolsSupport_Resources_swift, sizeof modules_DeveloperToolsSupport_Resources_swift - 1},
    {"modules/DeviceActivity/DeviceActivity.swift", modules_DeviceActivity_DeviceActivity_swift, sizeof modules_DeviceActivity_DeviceActivity_swift - 1},
    {"modules/DeviceCheck/DeviceCheck.swift", modules_DeviceCheck_DeviceCheck_swift, sizeof modules_DeviceCheck_DeviceCheck_swift - 1},
    {"modules/EventKit/Rooms.swift", modules_EventKit_Rooms_swift, sizeof modules_EventKit_Rooms_swift - 1},
    {"modules/EventKit/Store.swift", modules_EventKit_Store_swift, sizeof modules_EventKit_Store_swift - 1},
    {"modules/EventKit/Things.swift", modules_EventKit_Things_swift, sizeof modules_EventKit_Things_swift - 1},
    {"modules/EventKitUI/Controllers.swift", modules_EventKitUI_Controllers_swift, sizeof modules_EventKitUI_Controllers_swift - 1},
    {"modules/ExtensionFoundation/ExtensionFoundation.swift", modules_ExtensionFoundation_ExtensionFoundation_swift, sizeof modules_ExtensionFoundation_ExtensionFoundation_swift - 1},
    {"modules/ExternalAccessory/ExternalAccessory.swift", modules_ExternalAccessory_ExternalAccessory_swift, sizeof modules_ExternalAccessory_ExternalAccessory_swift - 1},
    {"modules/FamilyControls/FamilyControls.swift", modules_FamilyControls_FamilyControls_swift, sizeof modules_FamilyControls_FamilyControls_swift - 1},
    {"modules/FileProvider/FileProvider.swift", modules_FileProvider_FileProvider_swift, sizeof modules_FileProvider_FileProvider_swift - 1},
    {"modules/FoundationModels/Content.swift", modules_FoundationModels_Content_swift, sizeof modules_FoundationModels_Content_swift - 1},
    {"modules/FoundationModels/Session.swift", modules_FoundationModels_Session_swift, sizeof modules_FoundationModels_Session_swift - 1},
    {"modules/GLKit/GLKit.swift", modules_GLKit_GLKit_swift, sizeof modules_GLKit_GLKit_swift - 1},
    {"modules/GameController/GameController.swift", modules_GameController_GameController_swift, sizeof modules_GameController_GameController_swift - 1},
    {"modules/GameKit/GameKit.swift", modules_GameKit_GameKit_swift, sizeof modules_GameKit_GameKit_swift - 1},
    {"modules/GameplayKit/Chance.swift", modules_GameplayKit_Chance_swift, sizeof modules_GameplayKit_Chance_swift - 1},
    {"modules/GameplayKit/Worlds.swift", modules_GameplayKit_Worlds_swift, sizeof modules_GameplayKit_Worlds_swift - 1},
    {"modules/GeoToolbox/PlaceDescriptor.swift", modules_GeoToolbox_PlaceDescriptor_swift, sizeof modules_GeoToolbox_PlaceDescriptor_swift - 1},
    {"modules/GroupActivities/GroupActivities.swift", modules_GroupActivities_GroupActivities_swift, sizeof modules_GroupActivities_GroupActivities_swift - 1},
    {"modules/HealthKit/Queries.swift", modules_HealthKit_Queries_swift, sizeof modules_HealthKit_Queries_swift - 1},
    {"modules/HealthKit/Samples.swift", modules_HealthKit_Samples_swift, sizeof modules_HealthKit_Samples_swift - 1},
    {"modules/HealthKit/Store.swift", modules_HealthKit_Store_swift, sizeof modules_HealthKit_Store_swift - 1},
    {"modules/HealthKit/Types.swift", modules_HealthKit_Types_swift, sizeof modules_HealthKit_Types_swift - 1},
    {"modules/HealthKit/Units.swift", modules_HealthKit_Units_swift, sizeof modules_HealthKit_Units_swift - 1},
    {"modules/HealthKit/Workouts.swift", modules_HealthKit_Workouts_swift, sizeof modules_HealthKit_Workouts_swift - 1},
    {"modules/HomeKit/HomeKit.swift", modules_HomeKit_HomeKit_swift, sizeof modules_HomeKit_HomeKit_swift - 1},
    {"modules/IOSurface/IOSurface.swift", modules_IOSurface_IOSurface_swift, sizeof modules_IOSurface_IOSurface_swift - 1},
    {"modules/ImageIO/Files.swift", modules_ImageIO_Files_swift, sizeof modules_ImageIO_Files_swift - 1},
    {"modules/ImageIO/HeicWriting.swift", modules_ImageIO_HeicWriting_swift, sizeof modules_ImageIO_HeicWriting_swift - 1},
    {"modules/ImageIO/ImageIO.swift", modules_ImageIO_ImageIO_swift, sizeof modules_ImageIO_ImageIO_swift - 1},
    {"modules/ImageIO/Keys.swift", modules_ImageIO_Keys_swift, sizeof modules_ImageIO_Keys_swift - 1},
    {"modules/ImageIO/Notes.swift", modules_ImageIO_Notes_swift, sizeof modules_ImageIO_Notes_swift - 1},
    {"modules/ImagePlayground/ImagePlayground.swift", modules_ImagePlayground_ImagePlayground_swift, sizeof modules_ImagePlayground_ImagePlayground_swift - 1},
    {"modules/Intents/Intents.swift", modules_Intents_Intents_swift, sizeof modules_Intents_Intents_swift - 1},
    {"modules/IntentsUI/IntentsUI.swift", modules_IntentsUI_IntentsUI_swift, sizeof modules_IntentsUI_IntentsUI_swift - 1},
    {"modules/JavaScriptCore/Functions.swift", modules_JavaScriptCore_Functions_swift, sizeof modules_JavaScriptCore_Functions_swift - 1},
    {"modules/JavaScriptCore/JSContext.swift", modules_JavaScriptCore_JSContext_swift, sizeof modules_JavaScriptCore_JSContext_swift - 1},
    {"modules/JavaScriptCore/JSExport.swift", modules_JavaScriptCore_JSExport_swift, sizeof modules_JavaScriptCore_JSExport_swift - 1},
    {"modules/JavaScriptCore/JSValue.swift", modules_JavaScriptCore_JSValue_swift, sizeof modules_JavaScriptCore_JSValue_swift - 1},
    {"modules/JavaScriptCore/JSVirtualMachine.swift", modules_JavaScriptCore_JSVirtualMachine_swift, sizeof modules_JavaScriptCore_JSVirtualMachine_swift - 1},
    {"modules/JavaScriptCore/Wire.swift", modules_JavaScriptCore_Wire_swift, sizeof modules_JavaScriptCore_Wire_swift - 1},
    {"modules/JournalingSuggestions/JournalingSuggestions.swift", modules_JournalingSuggestions_JournalingSuggestions_swift, sizeof modules_JournalingSuggestions_JournalingSuggestions_swift - 1},
    {"modules/LinkPresentation/LinkPresentation.swift", modules_LinkPresentation_LinkPresentation_swift, sizeof modules_LinkPresentation_LinkPresentation_swift - 1},
    {"modules/LiveCommunicationKit/LiveCommunicationKit.swift", modules_LiveCommunicationKit_LiveCommunicationKit_swift, sizeof modules_LiveCommunicationKit_LiveCommunicationKit_swift - 1},
    {"modules/LocalAuthentication/Environment.swift", modules_LocalAuthentication_Environment_swift, sizeof modules_LocalAuthentication_Environment_swift - 1},
    {"modules/LocalAuthentication/LocalAuthentication.swift", modules_LocalAuthentication_LocalAuthentication_swift, sizeof modules_LocalAuthentication_LocalAuthentication_swift - 1},
    {"modules/LocalAuthentication/Rights.swift", modules_LocalAuthentication_Rights_swift, sizeof modules_LocalAuthentication_Rights_swift - 1},
    {"modules/MachO/MachO.swift", modules_MachO_MachO_swift, sizeof modules_MachO_MachO_swift - 1},
    {"modules/ManagedSettings/ManagedSettings.swift", modules_ManagedSettings_ManagedSettings_swift, sizeof modules_ManagedSettings_ManagedSettings_swift - 1},
    {"modules/MapKit/AnnotationViews.swift", modules_MapKit_AnnotationViews_swift, sizeof modules_MapKit_AnnotationViews_swift - 1},
    {"modules/MapKit/Camera.swift", modules_MapKit_Camera_swift, sizeof modules_MapKit_Camera_swift - 1},
    {"modules/MapKit/Controls.swift", modules_MapKit_Controls_swift, sizeof modules_MapKit_Controls_swift - 1},
    {"modules/MapKit/Geometry.swift", modules_MapKit_Geometry_swift, sizeof modules_MapKit_Geometry_swift - 1},
    {"modules/MapKit/Map.swift", modules_MapKit_Map_swift, sizeof modules_MapKit_Map_swift - 1},
    {"modules/MapKit/MapContent.swift", modules_MapKit_MapContent_swift, sizeof modules_MapKit_MapContent_swift - 1},
    {"modules/MapKit/MapView.swift", modules_MapKit_MapView_swift, sizeof modules_MapKit_MapView_swift - 1},
    {"modules/MapKit/Places.swift", modules_MapKit_Places_swift, sizeof modules_MapKit_Places_swift - 1},
    {"modules/MapKit/Renderers.swift", modules_MapKit_Renderers_swift, sizeof modules_MapKit_Renderers_swift - 1},
    {"modules/MapKit/Services.swift", modules_MapKit_Services_swift, sizeof modules_MapKit_Services_swift - 1},
    {"modules/MapKit/Shapes.swift", modules_MapKit_Shapes_swift, sizeof modules_MapKit_Shapes_swift - 1},
    {"modules/MediaAccessibility/MediaAccessibility.swift", modules_MediaAccessibility_MediaAccessibility_swift, sizeof modules_MediaAccessibility_MediaAccessibility_swift - 1},
    {"modules/MediaPlayer/Library.swift", modules_MediaPlayer_Library_swift, sizeof modules_MediaPlayer_Library_swift - 1},
    {"modules/MediaPlayer/NowPlaying.swift", modules_MediaPlayer_NowPlaying_swift, sizeof modules_MediaPlayer_NowPlaying_swift - 1},
    {"modules/MediaPlayer/Player.swift", modules_MediaPlayer_Player_swift, sizeof modules_MediaPlayer_Player_swift - 1},
    {"modules/MessageUI/MessageUI.swift", modules_MessageUI_MessageUI_swift, sizeof modules_MessageUI_MessageUI_swift - 1},
    {"modules/Messages/Messages.swift", modules_Messages_Messages_swift, sizeof modules_Messages_Messages_swift - 1},
    {"modules/Metal/Metal.swift", modules_Metal_Metal_swift, sizeof modules_Metal_Metal_swift - 1},
    {"modules/Metal/Processor.swift", modules_Metal_Processor_swift, sizeof modules_Metal_Processor_swift - 1},
    {"modules/MetalKit/MetalKit.swift", modules_MetalKit_MetalKit_swift, sizeof modules_MetalKit_MetalKit_swift - 1},
    {"modules/MetalPerformanceShaders/MetalPerformanceShaders.swift", modules_MetalPerformanceShaders_MetalPerformanceShaders_swift, sizeof modules_MetalPerformanceShaders_MetalPerformanceShaders_swift - 1},
    {"modules/MetricKit/MetricKit.swift", modules_MetricKit_MetricKit_swift, sizeof modules_MetricKit_MetricKit_swift - 1},
    {"modules/MobileCoreServices/MobileCoreServices.swift", modules_MobileCoreServices_MobileCoreServices_swift, sizeof modules_MobileCoreServices_MobileCoreServices_swift - 1},
    {"modules/ModelIO/Asset.swift", modules_ModelIO_Asset_swift, sizeof modules_ModelIO_Asset_swift - 1},
    {"modules/ModelIO/Buffers.swift", modules_ModelIO_Buffers_swift, sizeof modules_ModelIO_Buffers_swift - 1},
    {"modules/ModelIO/Files.swift", modules_ModelIO_Files_swift, sizeof modules_ModelIO_Files_swift - 1},
    {"modules/ModelIO/Kinds.swift", modules_ModelIO_Kinds_swift, sizeof modules_ModelIO_Kinds_swift - 1},
    {"modules/ModelIO/Material.swift", modules_ModelIO_Material_swift, sizeof modules_ModelIO_Material_swift - 1},
    {"modules/ModelIO/Mesh.swift", modules_ModelIO_Mesh_swift, sizeof modules_ModelIO_Mesh_swift - 1},
    {"modules/ModelIO/Objects.swift", modules_ModelIO_Objects_swift, sizeof modules_ModelIO_Objects_swift - 1},
    {"modules/ModelIO/Shapes.swift", modules_ModelIO_Shapes_swift, sizeof modules_ModelIO_Shapes_swift - 1},
    {"modules/MultipeerConnectivity/Browser.swift", modules_MultipeerConnectivity_Browser_swift, sizeof modules_MultipeerConnectivity_Browser_swift - 1},
    {"modules/MultipeerConnectivity/Nearby.swift", modules_MultipeerConnectivity_Nearby_swift, sizeof modules_MultipeerConnectivity_Nearby_swift - 1},
    {"modules/MultipeerConnectivity/Peers.swift", modules_MultipeerConnectivity_Peers_swift, sizeof modules_MultipeerConnectivity_Peers_swift - 1},
    {"modules/MultipeerConnectivity/Session.swift", modules_MultipeerConnectivity_Session_swift, sizeof modules_MultipeerConnectivity_Session_swift - 1},
    {"modules/MusicKit/MusicKit.swift", modules_MusicKit_MusicKit_swift, sizeof modules_MusicKit_MusicKit_swift - 1},
    {"modules/NaturalLanguage/Models.swift", modules_NaturalLanguage_Models_swift, sizeof modules_NaturalLanguage_Models_swift - 1},
    {"modules/NaturalLanguage/NaturalLanguage.swift", modules_NaturalLanguage_NaturalLanguage_swift, sizeof modules_NaturalLanguage_NaturalLanguage_swift - 1},
    {"modules/NaturalLanguage/Tokens.swift", modules_NaturalLanguage_Tokens_swift, sizeof modules_NaturalLanguage_Tokens_swift - 1},
    {"modules/NearbyInteraction/NearbyInteraction.swift", modules_NearbyInteraction_NearbyInteraction_swift, sizeof modules_NearbyInteraction_NearbyInteraction_swift - 1},
    {"modules/Network/Browser.swift", modules_Network_Browser_swift, sizeof modules_Network_Browser_swift - 1},
    {"modules/Network/C.swift", modules_Network_C_swift, sizeof modules_Network_C_swift - 1},
    {"modules/Network/Channel.swift", modules_Network_Channel_swift, sizeof modules_Network_Channel_swift - 1},
    {"modules/Network/Connection.swift", modules_Network_Connection_swift, sizeof modules_Network_Connection_swift - 1},
    {"modules/Network/Framer.swift", modules_Network_Framer_swift, sizeof modules_Network_Framer_swift - 1},
    {"modules/Network/Group.swift", modules_Network_Group_swift, sizeof modules_Network_Group_swift - 1},
    {"modules/Network/Network.swift", modules_Network_Network_swift, sizeof modules_Network_Network_swift - 1},
    {"modules/Network/Proxies.swift", modules_Network_Proxies_swift, sizeof modules_Network_Proxies_swift - 1},
    {"modules/Network/QUIC.swift", modules_Network_QUIC_swift, sizeof modules_Network_QUIC_swift - 1},
    {"modules/Network/Reports.swift", modules_Network_Reports_swift, sizeof modules_Network_Reports_swift - 1},
    {"modules/Network/Stacks.swift", modules_Network_Stacks_swift, sizeof modules_Network_Stacks_swift - 1},
    {"modules/Network/TLS.swift", modules_Network_TLS_swift, sizeof modules_Network_TLS_swift - 1},
    {"modules/Network/TXTRecordDecoder.swift", modules_Network_TXTRecordDecoder_swift, sizeof modules_Network_TXTRecordDecoder_swift - 1},
    {"modules/Network/WebSocket.swift", modules_Network_WebSocket_swift, sizeof modules_Network_WebSocket_swift - 1},
    {"modules/NetworkExtension/Filters.swift", modules_NetworkExtension_Filters_swift, sizeof modules_NetworkExtension_Filters_swift - 1},
    {"modules/NetworkExtension/Hotspot.swift", modules_NetworkExtension_Hotspot_swift, sizeof modules_NetworkExtension_Hotspot_swift - 1},
    {"modules/NetworkExtension/Managers.swift", modules_NetworkExtension_Managers_swift, sizeof modules_NetworkExtension_Managers_swift - 1},
    {"modules/NetworkExtension/Parts.swift", modules_NetworkExtension_Parts_swift, sizeof modules_NetworkExtension_Parts_swift - 1},
    {"modules/NetworkExtension/Providers.swift", modules_NetworkExtension_Providers_swift, sizeof modules_NetworkExtension_Providers_swift - 1},
    {"modules/NetworkExtension/Tunnels.swift", modules_NetworkExtension_Tunnels_swift, sizeof modules_NetworkExtension_Tunnels_swift - 1},
    {"modules/NetworkExtension/VPN.swift", modules_NetworkExtension_VPN_swift, sizeof modules_NetworkExtension_VPN_swift - 1},
    {"modules/NetworkExtension/WebFilters.swift", modules_NetworkExtension_WebFilters_swift, sizeof modules_NetworkExtension_WebFilters_swift - 1},
    {"modules/NotificationCenter/NotificationCenter.swift", modules_NotificationCenter_NotificationCenter_swift, sizeof modules_NotificationCenter_NotificationCenter_swift - 1},
    {"modules/PDFKit/Annotation.swift", modules_PDFKit_Annotation_swift, sizeof modules_PDFKit_Annotation_swift - 1},
    {"modules/PDFKit/Document.swift", modules_PDFKit_Document_swift, sizeof modules_PDFKit_Document_swift - 1},
    {"modules/PDFKit/Names.swift", modules_PDFKit_Names_swift, sizeof modules_PDFKit_Names_swift - 1},
    {"modules/PDFKit/Outline.swift", modules_PDFKit_Outline_swift, sizeof modules_PDFKit_Outline_swift - 1},
    {"modules/PDFKit/Page.swift", modules_PDFKit_Page_swift, sizeof modules_PDFKit_Page_swift - 1},
    {"modules/PDFKit/Selection.swift", modules_PDFKit_Selection_swift, sizeof modules_PDFKit_Selection_swift - 1},
    {"modules/PDFKit/View.swift", modules_PDFKit_View_swift, sizeof modules_PDFKit_View_swift - 1},
    {"modules/PDFKit/Words.swift", modules_PDFKit_Words_swift, sizeof modules_PDFKit_Words_swift - 1},
    {"modules/PDFKit/Writing.swift", modules_PDFKit_Writing_swift, sizeof modules_PDFKit_Writing_swift - 1},
    {"modules/PassKit/Passes.swift", modules_PassKit_Passes_swift, sizeof modules_PassKit_Passes_swift - 1},
    {"modules/PassKit/Payments.swift", modules_PassKit_Payments_swift, sizeof modules_PassKit_Payments_swift - 1},
    {"modules/PencilKit/Canvas.swift", modules_PencilKit_Canvas_swift, sizeof modules_PencilKit_Canvas_swift - 1},
    {"modules/PencilKit/Drawing.swift", modules_PencilKit_Drawing_swift, sizeof modules_PencilKit_Drawing_swift - 1},
    {"modules/PencilKit/Tools.swift", modules_PencilKit_Tools_swift, sizeof modules_PencilKit_Tools_swift - 1},
    {"modules/Photos/Changes.swift", modules_Photos_Changes_swift, sizeof modules_Photos_Changes_swift - 1},
    {"modules/Photos/Folders.swift", modules_Photos_Folders_swift, sizeof modules_Photos_Folders_swift - 1},
    {"modules/Photos/Images.swift", modules_Photos_Images_swift, sizeof modules_Photos_Images_swift - 1},
    {"modules/Photos/Photos.swift", modules_Photos_Photos_swift, sizeof modules_Photos_Photos_swift - 1},
    {"modules/Photos/Rest.swift", modules_Photos_Rest_swift, sizeof modules_Photos_Rest_swift - 1},
    {"modules/Photos/Story.swift", modules_Photos_Story_swift, sizeof modules_Photos_Story_swift - 1},
    {"modules/PhotosUI/Albums.swift", modules_PhotosUI_Albums_swift, sizeof modules_PhotosUI_Albums_swift - 1},
    {"modules/PhotosUI/Library.swift", modules_PhotosUI_Library_swift, sizeof modules_PhotosUI_Library_swift - 1},
    {"modules/PhotosUI/PhotosUI.swift", modules_PhotosUI_PhotosUI_swift, sizeof modules_PhotosUI_PhotosUI_swift - 1},
    {"modules/PushKit/PushKit.swift", modules_PushKit_PushKit_swift, sizeof modules_PushKit_PushKit_swift - 1},
    {"modules/PushToTalk/PushToTalk.swift", modules_PushToTalk_PushToTalk_swift, sizeof modules_PushToTalk_PushToTalk_swift - 1},
    {"modules/QuartzCore/Animations.swift", modules_QuartzCore_Animations_swift, sizeof modules_QuartzCore_Animations_swift - 1},
    {"modules/QuartzCore/Archive.swift", modules_QuartzCore_Archive_swift, sizeof modules_QuartzCore_Archive_swift - 1},
    {"modules/QuartzCore/Curl.swift", modules_QuartzCore_Curl_swift, sizeof modules_QuartzCore_Curl_swift - 1},
    {"modules/QuartzCore/Drawing.swift", modules_QuartzCore_Drawing_swift, sizeof modules_QuartzCore_Drawing_swift - 1},
    {"modules/QuartzCore/Emitters.swift", modules_QuartzCore_Emitters_swift, sizeof modules_QuartzCore_Emitters_swift - 1},
    {"modules/QuartzCore/Kinds.swift", modules_QuartzCore_Kinds_swift, sizeof modules_QuartzCore_Kinds_swift - 1},
    {"modules/QuartzCore/Layers.swift", modules_QuartzCore_Layers_swift, sizeof modules_QuartzCore_Layers_swift - 1},
    {"modules/QuartzCore/Metal.swift", modules_QuartzCore_Metal_swift, sizeof modules_QuartzCore_Metal_swift - 1},
    {"modules/QuartzCore/Movement.swift", modules_QuartzCore_Movement_swift, sizeof modules_QuartzCore_Movement_swift - 1},
    {"modules/QuartzCore/Names.swift", modules_QuartzCore_Names_swift, sizeof modules_QuartzCore_Names_swift - 1},
    {"modules/QuartzCore/Tiles.swift", modules_QuartzCore_Tiles_swift, sizeof modules_QuartzCore_Tiles_swift - 1},
    {"modules/QuickLook/QuickLook.swift", modules_QuickLook_QuickLook_swift, sizeof modules_QuickLook_QuickLook_swift - 1},
    {"modules/QuickLookThumbnailing/QuickLookThumbnailing.swift", modules_QuickLookThumbnailing_QuickLookThumbnailing_swift, sizeof modules_QuickLookThumbnailing_QuickLookThumbnailing_swift - 1},
    {"modules/RealityKit/Animation.swift", modules_RealityKit_Animation_swift, sizeof modules_RealityKit_Animation_swift - 1},
    {"modules/RealityKit/Entities.swift", modules_RealityKit_Entities_swift, sizeof modules_RealityKit_Entities_swift - 1},
    {"modules/RealityKit/Load.swift", modules_RealityKit_Load_swift, sizeof modules_RealityKit_Load_swift - 1},
    {"modules/RealityKit/LowLevel.swift", modules_RealityKit_LowLevel_swift, sizeof modules_RealityKit_LowLevel_swift - 1},
    {"modules/RealityKit/Materials.swift", modules_RealityKit_Materials_swift, sizeof modules_RealityKit_Materials_swift - 1},
    {"modules/RealityKit/Meshes.swift", modules_RealityKit_Meshes_swift, sizeof modules_RealityKit_Meshes_swift - 1},
    {"modules/RealityKit/Painter.swift", modules_RealityKit_Painter_swift, sizeof modules_RealityKit_Painter_swift - 1},
    {"modules/RealityKit/Parts.swift", modules_RealityKit_Parts_swift, sizeof modules_RealityKit_Parts_swift - 1},
    {"modules/RealityKit/Renderer.swift", modules_RealityKit_Renderer_swift, sizeof modules_RealityKit_Renderer_swift - 1},
    {"modules/RealityKit/Scene.swift", modules_RealityKit_Scene_swift, sizeof modules_RealityKit_Scene_swift - 1},
    {"modules/RealityKit/Shapes.swift", modules_RealityKit_Shapes_swift, sizeof modules_RealityKit_Shapes_swift - 1},
    {"modules/RealityKit/Values.swift", modules_RealityKit_Values_swift, sizeof modules_RealityKit_Values_swift - 1},
    {"modules/RealityKit/View.swift", modules_RealityKit_View_swift, sizeof modules_RealityKit_View_swift - 1},
    {"modules/ReplayKit/ReplayKit.swift", modules_ReplayKit_ReplayKit_swift, sizeof modules_ReplayKit_ReplayKit_swift - 1},
    {"modules/RoomPlan/RoomPlan.swift", modules_RoomPlan_RoomPlan_swift, sizeof modules_RoomPlan_RoomPlan_swift - 1},
    {"modules/SafariServices/PageScreen.swift", modules_SafariServices_PageScreen_swift, sizeof modules_SafariServices_PageScreen_swift - 1},
    {"modules/SafariServices/SafariServices.swift", modules_SafariServices_SafariServices_swift, sizeof modules_SafariServices_SafariServices_swift - 1},
    {"modules/SafetyKit/SafetyKit.swift", modules_SafetyKit_SafetyKit_swift, sizeof modules_SafetyKit_SafetyKit_swift - 1},
    {"modules/SceneKit/Actions.swift", modules_SceneKit_Actions_swift, sizeof modules_SceneKit_Actions_swift - 1},
    {"modules/SceneKit/Brush.swift", modules_SceneKit_Brush_swift, sizeof modules_SceneKit_Brush_swift - 1},
    {"modules/SceneKit/Files.swift", modules_SceneKit_Files_swift, sizeof modules_SceneKit_Files_swift - 1},
    {"modules/SceneKit/Geometry.swift", modules_SceneKit_Geometry_swift, sizeof modules_SceneKit_Geometry_swift - 1},
    {"modules/SceneKit/Materials.swift", modules_SceneKit_Materials_swift, sizeof modules_SceneKit_Materials_swift - 1},
    {"modules/SceneKit/Moves.swift", modules_SceneKit_Moves_swift, sizeof modules_SceneKit_Moves_swift - 1},
    {"modules/SceneKit/Node.swift", modules_SceneKit_Node_swift, sizeof modules_SceneKit_Node_swift - 1},
    {"modules/SceneKit/Paint.swift", modules_SceneKit_Paint_swift, sizeof modules_SceneKit_Paint_swift - 1},
    {"modules/SceneKit/Room.swift", modules_SceneKit_Room_swift, sizeof modules_SceneKit_Room_swift - 1},
    {"modules/SceneKit/Scene.swift", modules_SceneKit_Scene_swift, sizeof modules_SceneKit_Scene_swift - 1},
    {"modules/SceneKit/Shapes.swift", modules_SceneKit_Shapes_swift, sizeof modules_SceneKit_Shapes_swift - 1},
    {"modules/SceneKit/Texture.swift", modules_SceneKit_Texture_swift, sizeof modules_SceneKit_Texture_swift - 1},
    {"modules/SceneKit/Vectors.swift", modules_SceneKit_Vectors_swift, sizeof modules_SceneKit_Vectors_swift - 1},
    {"modules/SceneKit/View.swift", modules_SceneKit_View_swift, sizeof modules_SceneKit_View_swift - 1},
    {"modules/Security/Security.swift", modules_Security_Security_swift, sizeof modules_Security_Security_swift - 1},
    {"modules/SensitiveContentAnalysis/SensitiveContentAnalysis.swift", modules_SensitiveContentAnalysis_SensitiveContentAnalysis_swift, sizeof modules_SensitiveContentAnalysis_SensitiveContentAnalysis_swift - 1},
    {"modules/SharedWithYou/SharedWithYou.swift", modules_SharedWithYou_SharedWithYou_swift, sizeof modules_SharedWithYou_SharedWithYou_swift - 1},
    {"modules/ShazamKit/ShazamKit.swift", modules_ShazamKit_ShazamKit_swift, sizeof modules_ShazamKit_ShazamKit_swift - 1},
    {"modules/Social/Social.swift", modules_Social_Social_swift, sizeof modules_Social_Social_swift - 1},
    {"modules/SoundAnalysis/SoundAnalysis.swift", modules_SoundAnalysis_SoundAnalysis_swift, sizeof modules_SoundAnalysis_SoundAnalysis_swift - 1},
    {"modules/Spatial/Spatial.swift", modules_Spatial_Spatial_swift, sizeof modules_Spatial_Spatial_swift - 1},
    {"modules/Speech/Speech.swift", modules_Speech_Speech_swift, sizeof modules_Speech_Speech_swift - 1},
    {"modules/SpriteKit/Actions.swift", modules_SpriteKit_Actions_swift, sizeof modules_SpriteKit_Actions_swift - 1},
    {"modules/SpriteKit/Archive.swift", modules_SpriteKit_Archive_swift, sizeof modules_SpriteKit_Archive_swift - 1},
    {"modules/SpriteKit/Constraints.swift", modules_SpriteKit_Constraints_swift, sizeof modules_SpriteKit_Constraints_swift - 1},
    {"modules/SpriteKit/Emitter.swift", modules_SpriteKit_Emitter_swift, sizeof modules_SpriteKit_Emitter_swift - 1},
    {"modules/SpriteKit/Node.swift", modules_SpriteKit_Node_swift, sizeof modules_SpriteKit_Node_swift - 1},
    {"modules/SpriteKit/Physics.swift", modules_SpriteKit_Physics_swift, sizeof modules_SpriteKit_Physics_swift - 1},
    {"modules/SpriteKit/Scene.swift", modules_SpriteKit_Scene_swift, sizeof modules_SpriteKit_Scene_swift - 1},
    {"modules/SpriteKit/Solver.swift", modules_SpriteKit_Solver_swift, sizeof modules_SpriteKit_Solver_swift - 1},
    {"modules/SpriteKit/Sprites.swift", modules_SpriteKit_Sprites_swift, sizeof modules_SpriteKit_Sprites_swift - 1},
    {"modules/SpriteKit/Textures.swift", modules_SpriteKit_Textures_swift, sizeof modules_SpriteKit_Textures_swift - 1},
    {"modules/SpriteKit/Tiles.swift", modules_SpriteKit_Tiles_swift, sizeof modules_SpriteKit_Tiles_swift - 1},
    {"modules/StoreKit/Ads.swift", modules_StoreKit_Ads_swift, sizeof modules_StoreKit_Ads_swift - 1},
    {"modules/StoreKit/Older.swift", modules_StoreKit_Older_swift, sizeof modules_StoreKit_Older_swift - 1},
    {"modules/StoreKit/Outside.swift", modules_StoreKit_Outside_swift, sizeof modules_StoreKit_Outside_swift - 1},
    {"modules/StoreKit/Plans.swift", modules_StoreKit_Plans_swift, sizeof modules_StoreKit_Plans_swift - 1},
    {"modules/StoreKit/Product.swift", modules_StoreKit_Product_swift, sizeof modules_StoreKit_Product_swift - 1},
    {"modules/StoreKit/Shop.swift", modules_StoreKit_Shop_swift, sizeof modules_StoreKit_Shop_swift - 1},
    {"modules/StoreKit/Views.swift", modules_StoreKit_Views_swift, sizeof modules_StoreKit_Views_swift - 1},
    {"modules/StoreKitTest/StoreKitTest.swift", modules_StoreKitTest_StoreKitTest_swift, sizeof modules_StoreKitTest_StoreKitTest_swift - 1},
    {"modules/SwiftData/Container.swift", modules_SwiftData_Container_swift, sizeof modules_SwiftData_Container_swift - 1},
    {"modules/SwiftData/Context.swift", modules_SwiftData_Context_swift, sizeof modules_SwiftData_Context_swift - 1},
    {"modules/SwiftData/DataStore.swift", modules_SwiftData_DataStore_swift, sizeof modules_SwiftData_DataStore_swift - 1},
    {"modules/SwiftData/History.swift", modules_SwiftData_History_swift, sizeof modules_SwiftData_History_swift - 1},
    {"modules/SwiftData/Model.swift", modules_SwiftData_Model_swift, sizeof modules_SwiftData_Model_swift - 1},
    {"modules/SwiftData/Observer.swift", modules_SwiftData_Observer_swift, sizeof modules_SwiftData_Observer_swift - 1},
    {"modules/SwiftData/Schema.swift", modules_SwiftData_Schema_swift, sizeof modules_SwiftData_Schema_swift - 1},
    {"modules/SwiftUI/Accessibility.swift", modules_SwiftUI_Accessibility_swift, sizeof modules_SwiftUI_Accessibility_swift - 1},
    {"modules/SwiftUI/Alerting.swift", modules_SwiftUI_Alerting_swift, sizeof modules_SwiftUI_Alerting_swift - 1},
    {"modules/SwiftUI/Animation.swift", modules_SwiftUI_Animation_swift, sizeof modules_SwiftUI_Animation_swift - 1},
    {"modules/SwiftUI/Arranged.swift", modules_SwiftUI_Arranged_swift, sizeof modules_SwiftUI_Arranged_swift - 1},
    {"modules/SwiftUI/Asking.swift", modules_SwiftUI_Asking_swift, sizeof modules_SwiftUI_Asking_swift - 1},
    {"modules/SwiftUI/AsyncImage.swift", modules_SwiftUI_AsyncImage_swift, sizeof modules_SwiftUI_AsyncImage_swift - 1},
    {"modules/SwiftUI/Bars.swift", modules_SwiftUI_Bars_swift, sizeof modules_SwiftUI_Bars_swift - 1},
    {"modules/SwiftUI/Boxes.swift", modules_SwiftUI_Boxes_swift, sizeof modules_SwiftUI_Boxes_swift - 1},
    {"modules/SwiftUI/Bridge.swift", modules_SwiftUI_Bridge_swift, sizeof modules_SwiftUI_Bridge_swift - 1},
    {"modules/SwiftUI/Brighter.swift", modules_SwiftUI_Brighter_swift, sizeof modules_SwiftUI_Brighter_swift - 1},
    {"modules/SwiftUI/Carrying.swift", modules_SwiftUI_Carrying_swift, sizeof modules_SwiftUI_Carrying_swift - 1},
    {"modules/SwiftUI/Choosing.swift", modules_SwiftUI_Choosing_swift, sizeof modules_SwiftUI_Choosing_swift - 1},
    {"modules/SwiftUI/Chosen.swift", modules_SwiftUI_Chosen_swift, sizeof modules_SwiftUI_Chosen_swift - 1},
    {"modules/SwiftUI/Clips.swift", modules_SwiftUI_Clips_swift, sizeof modules_SwiftUI_Clips_swift - 1},
    {"modules/SwiftUI/Columns.swift", modules_SwiftUI_Columns_swift, sizeof modules_SwiftUI_Columns_swift - 1},
    {"modules/SwiftUI/Concentric.swift", modules_SwiftUI_Concentric_swift, sizeof modules_SwiftUI_Concentric_swift - 1},
    {"modules/SwiftUI/Containers.swift", modules_SwiftUI_Containers_swift, sizeof modules_SwiftUI_Containers_swift - 1},
    {"modules/SwiftUI/Controls.swift", modules_SwiftUI_Controls_swift, sizeof modules_SwiftUI_Controls_swift - 1},
    {"modules/SwiftUI/Doing.swift", modules_SwiftUI_Doing_swift, sizeof modules_SwiftUI_Doing_swift - 1},
    {"modules/SwiftUI/Dragging.swift", modules_SwiftUI_Dragging_swift, sizeof modules_SwiftUI_Dragging_swift - 1},
    {"modules/SwiftUI/Drawing.swift", modules_SwiftUI_Drawing_swift, sizeof modules_SwiftUI_Drawing_swift - 1},
    {"modules/SwiftUI/Edges.swift", modules_SwiftUI_Edges_swift, sizeof modules_SwiftUI_Edges_swift - 1},
    {"modules/SwiftUI/Editable.swift", modules_SwiftUI_Editable_swift, sizeof modules_SwiftUI_Editable_swift - 1},
    {"modules/SwiftUI/Fields.swift", modules_SwiftUI_Fields_swift, sizeof modules_SwiftUI_Fields_swift - 1},
    {"modules/SwiftUI/Filing.swift", modules_SwiftUI_Filing_swift, sizeof modules_SwiftUI_Filing_swift - 1},
    {"modules/SwiftUI/Finer.swift", modules_SwiftUI_Finer_swift, sizeof modules_SwiftUI_Finer_swift - 1},
    {"modules/SwiftUI/Focusing.swift", modules_SwiftUI_Focusing_swift, sizeof modules_SwiftUI_Focusing_swift - 1},
    {"modules/SwiftUI/Formatting.swift", modules_SwiftUI_Formatting_swift, sizeof modules_SwiftUI_Formatting_swift - 1},
    {"modules/SwiftUI/Gauges.swift", modules_SwiftUI_Gauges_swift, sizeof modules_SwiftUI_Gauges_swift - 1},
    {"modules/SwiftUI/Gestures.swift", modules_SwiftUI_Gestures_swift, sizeof modules_SwiftUI_Gestures_swift - 1},
    {"modules/SwiftUI/Glass.swift", modules_SwiftUI_Glass_swift, sizeof modules_SwiftUI_Glass_swift - 1},
    {"modules/SwiftUI/Graphics.swift", modules_SwiftUI_Graphics_swift, sizeof modules_SwiftUI_Graphics_swift - 1},
    {"modules/SwiftUI/Host.swift", modules_SwiftUI_Host_swift, sizeof modules_SwiftUI_Host_swift - 1},
    {"modules/SwiftUI/Hosted.swift", modules_SwiftUI_Hosted_swift, sizeof modules_SwiftUI_Hosted_swift - 1},
    {"modules/SwiftUI/Inputs.swift", modules_SwiftUI_Inputs_swift, sizeof modules_SwiftUI_Inputs_swift - 1},
    {"modules/SwiftUI/Inserting.swift", modules_SwiftUI_Inserting_swift, sizeof modules_SwiftUI_Inserting_swift - 1},
    {"modules/SwiftUI/ItemMenus.swift", modules_SwiftUI_ItemMenus_swift, sizeof modules_SwiftUI_ItemMenus_swift - 1},
    {"modules/SwiftUI/Keeping.swift", modules_SwiftUI_Keeping_swift, sizeof modules_SwiftUI_Keeping_swift - 1},
    {"modules/SwiftUI/Keys.swift", modules_SwiftUI_Keys_swift, sizeof modules_SwiftUI_Keys_swift - 1},
    {"modules/SwiftUI/KitValues.swift", modules_SwiftUI_KitValues_swift, sizeof modules_SwiftUI_KitValues_swift - 1},
    {"modules/SwiftUI/Layout.swift", modules_SwiftUI_Layout_swift, sizeof modules_SwiftUI_Layout_swift - 1},
    {"modules/SwiftUI/Lazy.swift", modules_SwiftUI_Lazy_swift, sizeof modules_SwiftUI_Lazy_swift - 1},
    {"modules/SwiftUI/Lent.swift", modules_SwiftUI_Lent_swift, sizeof modules_SwiftUI_Lent_swift - 1},
    {"modules/SwiftUI/Letters.swift", modules_SwiftUI_Letters_swift, sizeof modules_SwiftUI_Letters_swift - 1},
    {"modules/SwiftUI/LiveText.swift", modules_SwiftUI_LiveText_swift, sizeof modules_SwiftUI_LiveText_swift - 1},
    {"modules/SwiftUI/Looks.swift", modules_SwiftUI_Looks_swift, sizeof modules_SwiftUI_Looks_swift - 1},
    {"modules/SwiftUI/Margins.swift", modules_SwiftUI_Margins_swift, sizeof modules_SwiftUI_Margins_swift - 1},
    {"modules/SwiftUI/Menus.swift", modules_SwiftUI_Menus_swift, sizeof modules_SwiftUI_Menus_swift - 1},
    {"modules/SwiftUI/Meshes.swift", modules_SwiftUI_Meshes_swift, sizeof modules_SwiftUI_Meshes_swift - 1},
    {"modules/SwiftUI/Modifiers.swift", modules_SwiftUI_Modifiers_swift, sizeof modules_SwiftUI_Modifiers_swift - 1},
    {"modules/SwiftUI/Moving.swift", modules_SwiftUI_Moving_swift, sizeof modules_SwiftUI_Moving_swift - 1},
    {"modules/SwiftUI/Newer.swift", modules_SwiftUI_Newer_swift, sizeof modules_SwiftUI_Newer_swift - 1},
    {"modules/SwiftUI/Nodes.swift", modules_SwiftUI_Nodes_swift, sizeof modules_SwiftUI_Nodes_swift - 1},
    {"modules/SwiftUI/Older.swift", modules_SwiftUI_Older_swift, sizeof modules_SwiftUI_Older_swift - 1},
    {"modules/SwiftUI/Opening.swift", modules_SwiftUI_Opening_swift, sizeof modules_SwiftUI_Opening_swift - 1},
    {"modules/SwiftUI/Outlines.swift", modules_SwiftUI_Outlines_swift, sizeof modules_SwiftUI_Outlines_swift - 1},
    {"modules/SwiftUI/Parts.swift", modules_SwiftUI_Parts_swift, sizeof modules_SwiftUI_Parts_swift - 1},
    {"modules/SwiftUI/Phases.swift", modules_SwiftUI_Phases_swift, sizeof modules_SwiftUI_Phases_swift - 1},
    {"modules/SwiftUI/Picked.swift", modules_SwiftUI_Picked_swift, sizeof modules_SwiftUI_Picked_swift - 1},
    {"modules/SwiftUI/Pinning.swift", modules_SwiftUI_Pinning_swift, sizeof modules_SwiftUI_Pinning_swift - 1},
    {"modules/SwiftUI/Presenting.swift", modules_SwiftUI_Presenting_swift, sizeof modules_SwiftUI_Presenting_swift - 1},
    {"modules/SwiftUI/Pressing.swift", modules_SwiftUI_Pressing_swift, sizeof modules_SwiftUI_Pressing_swift - 1},
    {"modules/SwiftUI/Recognizers.swift", modules_SwiftUI_Recognizers_swift, sizeof modules_SwiftUI_Recognizers_swift - 1},
    {"modules/SwiftUI/Reordering.swift", modules_SwiftUI_Reordering_swift, sizeof modules_SwiftUI_Reordering_swift - 1},
    {"modules/SwiftUI/Reshaped.swift", modules_SwiftUI_Reshaped_swift, sizeof modules_SwiftUI_Reshaped_swift - 1},
    {"modules/SwiftUI/Resources.swift", modules_SwiftUI_Resources_swift, sizeof modules_SwiftUI_Resources_swift - 1},
    {"modules/SwiftUI/Rows.swift", modules_SwiftUI_Rows_swift, sizeof modules_SwiftUI_Rows_swift - 1},
    {"modules/SwiftUI/SavedPath.swift", modules_SwiftUI_SavedPath_swift, sizeof modules_SwiftUI_SavedPath_swift - 1},
    {"modules/SwiftUI/Scrolling.swift", modules_SwiftUI_Scrolling_swift, sizeof modules_SwiftUI_Scrolling_swift - 1},
    {"modules/SwiftUI/Searching.swift", modules_SwiftUI_Searching_swift, sizeof modules_SwiftUI_Searching_swift - 1},
    {"modules/SwiftUI/Sessions.swift", modules_SwiftUI_Sessions_swift, sizeof modules_SwiftUI_Sessions_swift - 1},
    {"modules/SwiftUI/Shapes.swift", modules_SwiftUI_Shapes_swift, sizeof modules_SwiftUI_Shapes_swift - 1},
    {"modules/SwiftUI/Shells.swift", modules_SwiftUI_Shells_swift, sizeof modules_SwiftUI_Shells_swift - 1},
    {"modules/SwiftUI/Sides.swift", modules_SwiftUI_Sides_swift, sizeof modules_SwiftUI_Sides_swift - 1},
    {"modules/SwiftUI/Spacing.swift", modules_SwiftUI_Spacing_swift, sizeof modules_SwiftUI_Spacing_swift - 1},
    {"modules/SwiftUI/Speaking.swift", modules_SwiftUI_Speaking_swift, sizeof modules_SwiftUI_Speaking_swift - 1},
    {"modules/SwiftUI/Springs.swift", modules_SwiftUI_Springs_swift, sizeof modules_SwiftUI_Springs_swift - 1},
    {"modules/SwiftUI/Stacked.swift", modules_SwiftUI_Stacked_swift, sizeof modules_SwiftUI_Stacked_swift - 1},
    {"modules/SwiftUI/Stacks.swift", modules_SwiftUI_Stacks_swift, sizeof modules_SwiftUI_Stacks_swift - 1},
    {"modules/SwiftUI/State.swift", modules_SwiftUI_State_swift, sizeof modules_SwiftUI_State_swift - 1},
    {"modules/SwiftUI/Styles.swift", modules_SwiftUI_Styles_swift, sizeof modules_SwiftUI_Styles_swift - 1},
    {"modules/SwiftUI/Surroundings.swift", modules_SwiftUI_Surroundings_swift, sizeof modules_SwiftUI_Surroundings_swift - 1},
    {"modules/SwiftUI/Symbols.swift", modules_SwiftUI_Symbols_swift, sizeof modules_SwiftUI_Symbols_swift - 1},
    {"modules/SwiftUI/SystemFormats.swift", modules_SwiftUI_SystemFormats_swift, sizeof modules_SwiftUI_SystemFormats_swift - 1},
    {"modules/SwiftUI/TabContents.swift", modules_SwiftUI_TabContents_swift, sizeof modules_SwiftUI_TabContents_swift - 1},
    {"modules/SwiftUI/Tables.swift", modules_SwiftUI_Tables_swift, sizeof modules_SwiftUI_Tables_swift - 1},
    {"modules/SwiftUI/Tabs.swift", modules_SwiftUI_Tabs_swift, sizeof modules_SwiftUI_Tabs_swift - 1},
    {"modules/SwiftUI/Text.swift", modules_SwiftUI_Text_swift, sizeof modules_SwiftUI_Text_swift - 1},
    {"modules/SwiftUI/Ticks.swift", modules_SwiftUI_Ticks_swift, sizeof modules_SwiftUI_Ticks_swift - 1},
    {"modules/SwiftUI/Titles.swift", modules_SwiftUI_Titles_swift, sizeof modules_SwiftUI_Titles_swift - 1},
    {"modules/SwiftUI/Touching.swift", modules_SwiftUI_Touching_swift, sizeof modules_SwiftUI_Touching_swift - 1},
    {"modules/SwiftUI/Tree.swift", modules_SwiftUI_Tree_swift, sizeof modules_SwiftUI_Tree_swift - 1},
    {"modules/SwiftUI/TypedPayload.swift", modules_SwiftUI_TypedPayload_swift, sizeof modules_SwiftUI_TypedPayload_swift - 1},
    {"modules/SwiftUI/Values.swift", modules_SwiftUI_Values_swift, sizeof modules_SwiftUI_Values_swift - 1},
    {"modules/SwiftUI/Variants.swift", modules_SwiftUI_Variants_swift, sizeof modules_SwiftUI_Variants_swift - 1},
    {"modules/SwiftUI/Views.swift", modules_SwiftUI_Views_swift, sizeof modules_SwiftUI_Views_swift - 1},
    {"modules/SwiftUI/Wheels.swift", modules_SwiftUI_Wheels_swift, sizeof modules_SwiftUI_Wheels_swift - 1},
    {"modules/SwiftUI/Words.swift", modules_SwiftUI_Words_swift, sizeof modules_SwiftUI_Words_swift - 1},
    {"modules/SwiftUI/Worth.swift", modules_SwiftUI_Worth_swift, sizeof modules_SwiftUI_Worth_swift - 1},
    {"modules/SwiftUI/Zooming.swift", modules_SwiftUI_Zooming_swift, sizeof modules_SwiftUI_Zooming_swift - 1},
    {"modules/Symbols/Effects.swift", modules_Symbols_Effects_swift, sizeof modules_Symbols_Effects_swift - 1},
    {"modules/SystemConfiguration/CaptiveNetwork.swift", modules_SystemConfiguration_CaptiveNetwork_swift, sizeof modules_SystemConfiguration_CaptiveNetwork_swift - 1},
    {"modules/SystemConfiguration/Reachability.swift", modules_SystemConfiguration_Reachability_swift, sizeof modules_SystemConfiguration_Reachability_swift - 1},
    {"modules/Testing/Attachments.swift", modules_Testing_Attachments_swift, sizeof modules_Testing_Attachments_swift - 1},
    {"modules/Testing/Exits.swift", modules_Testing_Exits_swift, sizeof modules_Testing_Exits_swift - 1},
    {"modules/Testing/Running.swift", modules_Testing_Running_swift, sizeof modules_Testing_Running_swift - 1},
    {"modules/Testing/Testing.swift", modules_Testing_Testing_swift, sizeof modules_Testing_Testing_swift - 1},
    {"modules/Testing/Tests.swift", modules_Testing_Tests_swift, sizeof modules_Testing_Tests_swift - 1},
    {"modules/Testing/Traits.swift", modules_Testing_Traits_swift, sizeof modules_Testing_Traits_swift - 1},
    {"modules/TipKit/Tips.swift", modules_TipKit_Tips_swift, sizeof modules_TipKit_Tips_swift - 1},
    {"modules/TipKit/Views.swift", modules_TipKit_Views_swift, sizeof modules_TipKit_Views_swift - 1},
    {"modules/Translation/Translation.swift", modules_Translation_Translation_swift, sizeof modules_Translation_Translation_swift - 1},
    {"modules/UIKit/Accessibility.swift", modules_UIKit_Accessibility_swift, sizeof modules_UIKit_Accessibility_swift - 1},
    {"modules/UIKit/AccessibilityMore.swift", modules_UIKit_AccessibilityMore_swift, sizeof modules_UIKit_AccessibilityMore_swift - 1},
    {"modules/UIKit/AccessibilityNames.swift", modules_UIKit_AccessibilityNames_swift, sizeof modules_UIKit_AccessibilityNames_swift - 1},
    {"modules/UIKit/ActivityItems.swift", modules_UIKit_ActivityItems_swift, sizeof modules_UIKit_ActivityItems_swift - 1},
    {"modules/UIKit/Animating.swift", modules_UIKit_Animating_swift, sizeof modules_UIKit_Animating_swift - 1},
    {"modules/UIKit/Animators.swift", modules_UIKit_Animators_swift, sizeof modules_UIKit_Animators_swift - 1},
    {"modules/UIKit/Appearing.swift", modules_UIKit_Appearing_swift, sizeof modules_UIKit_Appearing_swift - 1},
    {"modules/UIKit/Application.swift", modules_UIKit_Application_swift, sizeof modules_UIKit_Application_swift - 1},
    {"modules/UIKit/Archives.swift", modules_UIKit_Archives_swift, sizeof modules_UIKit_Archives_swift - 1},
    {"modules/UIKit/Around.swift", modules_UIKit_Around_swift, sizeof modules_UIKit_Around_swift - 1},
    {"modules/UIKit/AskedApp.swift", modules_UIKit_AskedApp_swift, sizeof modules_UIKit_AskedApp_swift - 1},
    {"modules/UIKit/Audits.swift", modules_UIKit_Audits_swift, sizeof modules_UIKit_Audits_swift - 1},
    {"modules/UIKit/Banners.swift", modules_UIKit_Banners_swift, sizeof modules_UIKit_Banners_swift - 1},
    {"modules/UIKit/BarItems.swift", modules_UIKit_BarItems_swift, sizeof modules_UIKit_BarItems_swift - 1},
    {"modules/UIKit/BarLooks.swift", modules_UIKit_BarLooks_swift, sizeof modules_UIKit_BarLooks_swift - 1},
    {"modules/UIKit/Bars.swift", modules_UIKit_Bars_swift, sizeof modules_UIKit_Bars_swift - 1},
    {"modules/UIKit/BarsHiding.swift", modules_UIKit_BarsHiding_swift, sizeof modules_UIKit_BarsHiding_swift - 1},
    {"modules/UIKit/BarsMore.swift", modules_UIKit_BarsMore_swift, sizeof modules_UIKit_BarsMore_swift - 1},
    {"modules/UIKit/Between.swift", modules_UIKit_Between_swift, sizeof modules_UIKit_Between_swift - 1},
    {"modules/UIKit/Blocks.swift", modules_UIKit_Blocks_swift, sizeof modules_UIKit_Blocks_swift - 1},
    {"modules/UIKit/BoardCells.swift", modules_UIKit_BoardCells_swift, sizeof modules_UIKit_BoardCells_swift - 1},
    {"modules/UIKit/BoardControllers.swift", modules_UIKit_BoardControllers_swift, sizeof modules_UIKit_BoardControllers_swift - 1},
    {"modules/UIKit/BoardControls.swift", modules_UIKit_BoardControls_swift, sizeof modules_UIKit_BoardControls_swift - 1},
    {"modules/UIKit/BoardFile.swift", modules_UIKit_BoardFile_swift, sizeof modules_UIKit_BoardFile_swift - 1},
    {"modules/UIKit/BoardLaunch.swift", modules_UIKit_BoardLaunch_swift, sizeof modules_UIKit_BoardLaunch_swift - 1},
    {"modules/UIKit/BoardTurns.swift", modules_UIKit_BoardTurns_swift, sizeof modules_UIKit_BoardTurns_swift - 1},
    {"modules/UIKit/BoardViews.swift", modules_UIKit_BoardViews_swift, sizeof modules_UIKit_BoardViews_swift - 1},
    {"modules/UIKit/Boards.swift", modules_UIKit_Boards_swift, sizeof modules_UIKit_Boards_swift - 1},
    {"modules/UIKit/Bodies.swift", modules_UIKit_Bodies_swift, sizeof modules_UIKit_Bodies_swift - 1},
    {"modules/UIKit/ButtonLook.swift", modules_UIKit_ButtonLook_swift, sizeof modules_UIKit_ButtonLook_swift - 1},
    {"modules/UIKit/Calendar.swift", modules_UIKit_Calendar_swift, sizeof modules_UIKit_Calendar_swift - 1},
    {"modules/UIKit/CalendarView.swift", modules_UIKit_CalendarView_swift, sizeof modules_UIKit_CalendarView_swift - 1},
    {"modules/UIKit/Catalogue.swift", modules_UIKit_Catalogue_swift, sizeof modules_UIKit_Catalogue_swift - 1},
    {"modules/UIKit/Cells.swift", modules_UIKit_Cells_swift, sizeof modules_UIKit_Cells_swift - 1},
    {"modules/UIKit/Choosing.swift", modules_UIKit_Choosing_swift, sizeof modules_UIKit_Choosing_swift - 1},
    {"modules/UIKit/ChosenWords.swift", modules_UIKit_ChosenWords_swift, sizeof modules_UIKit_ChosenWords_swift - 1},
    {"modules/UIKit/Coasting.swift", modules_UIKit_Coasting_swift, sizeof modules_UIKit_Coasting_swift - 1},
    {"modules/UIKit/Collation.swift", modules_UIKit_Collation_swift, sizeof modules_UIKit_Collation_swift - 1},
    {"modules/UIKit/Collection.swift", modules_UIKit_Collection_swift, sizeof modules_UIKit_Collection_swift - 1},
    {"modules/UIKit/CollectionCells.swift", modules_UIKit_CollectionCells_swift, sizeof modules_UIKit_CollectionCells_swift - 1},
    {"modules/UIKit/CollectionLayout.swift", modules_UIKit_CollectionLayout_swift, sizeof modules_UIKit_CollectionLayout_swift - 1},
    {"modules/UIKit/CollectionSource.swift", modules_UIKit_CollectionSource_swift, sizeof modules_UIKit_CollectionSource_swift - 1},
    {"modules/UIKit/CollectionTold.swift", modules_UIKit_CollectionTold_swift, sizeof modules_UIKit_CollectionTold_swift - 1},
    {"modules/UIKit/ColorPicker.swift", modules_UIKit_ColorPicker_swift, sizeof modules_UIKit_ColorPicker_swift - 1},
    {"modules/UIKit/Compositional.swift", modules_UIKit_Compositional_swift, sizeof modules_UIKit_Compositional_swift - 1},
    {"modules/UIKit/Conforms.swift", modules_UIKit_Conforms_swift, sizeof modules_UIKit_Conforms_swift - 1},
    {"modules/UIKit/Constraints.swift", modules_UIKit_Constraints_swift, sizeof modules_UIKit_Constraints_swift - 1},
    {"modules/UIKit/Content.swift", modules_UIKit_Content_swift, sizeof modules_UIKit_Content_swift - 1},
    {"modules/UIKit/Controllers.swift", modules_UIKit_Controllers_swift, sizeof modules_UIKit_Controllers_swift - 1},
    {"modules/UIKit/Controls.swift", modules_UIKit_Controls_swift, sizeof modules_UIKit_Controls_swift - 1},
    {"modules/UIKit/Diffable.swift", modules_UIKit_Diffable_swift, sizeof modules_UIKit_Diffable_swift - 1},
    {"modules/UIKit/DocumentHead.swift", modules_UIKit_DocumentHead_swift, sizeof modules_UIKit_DocumentHead_swift - 1},
    {"modules/UIKit/DocumentPicker.swift", modules_UIKit_DocumentPicker_swift, sizeof modules_UIKit_DocumentPicker_swift - 1},
    {"modules/UIKit/DocumentScreens.swift", modules_UIKit_DocumentScreens_swift, sizeof modules_UIKit_DocumentScreens_swift - 1},
    {"modules/UIKit/Documents.swift", modules_UIKit_Documents_swift, sizeof modules_UIKit_Documents_swift - 1},
    {"modules/UIKit/DragFigure.swift", modules_UIKit_DragFigure_swift, sizeof modules_UIKit_DragFigure_swift - 1},
    {"modules/UIKit/Dragging.swift", modules_UIKit_Dragging_swift, sizeof modules_UIKit_Dragging_swift - 1},
    {"modules/UIKit/Drawing.swift", modules_UIKit_Drawing_swift, sizeof modules_UIKit_Drawing_swift - 1},
    {"modules/UIKit/Dynamics.swift", modules_UIKit_Dynamics_swift, sizeof modules_UIKit_Dynamics_swift - 1},
    {"modules/UIKit/Echo.swift", modules_UIKit_Echo_swift, sizeof modules_UIKit_Echo_swift - 1},
    {"modules/UIKit/EdgeEffects.swift", modules_UIKit_EdgeEffects_swift, sizeof modules_UIKit_EdgeEffects_swift - 1},
    {"modules/UIKit/EditMenu.swift", modules_UIKit_EditMenu_swift, sizeof modules_UIKit_EditMenu_swift - 1},
    {"modules/UIKit/Evened.swift", modules_UIKit_Evened_swift, sizeof modules_UIKit_Evened_swift - 1},
    {"modules/UIKit/Events.swift", modules_UIKit_Events_swift, sizeof modules_UIKit_Events_swift - 1},
    {"modules/UIKit/FilePages.swift", modules_UIKit_FilePages_swift, sizeof modules_UIKit_FilePages_swift - 1},
    {"modules/UIKit/Finding.swift", modules_UIKit_Finding_swift, sizeof modules_UIKit_Finding_swift - 1},
    {"modules/UIKit/Fingers.swift", modules_UIKit_Fingers_swift, sizeof modules_UIKit_Fingers_swift - 1},
    {"modules/UIKit/FlowLayout.swift", modules_UIKit_FlowLayout_swift, sizeof modules_UIKit_FlowLayout_swift - 1},
    {"modules/UIKit/FocusNames.swift", modules_UIKit_FocusNames_swift, sizeof modules_UIKit_FocusNames_swift - 1},
    {"modules/UIKit/Folding.swift", modules_UIKit_Folding_swift, sizeof modules_UIKit_Folding_swift - 1},
    {"modules/UIKit/FontPicker.swift", modules_UIKit_FontPicker_swift, sizeof modules_UIKit_FontPicker_swift - 1},
    {"modules/UIKit/Fragments.swift", modules_UIKit_Fragments_swift, sizeof modules_UIKit_Fragments_swift - 1},
    {"modules/UIKit/Gestures.swift", modules_UIKit_Gestures_swift, sizeof modules_UIKit_Gestures_swift - 1},
    {"modules/UIKit/Glass.swift", modules_UIKit_Glass_swift, sizeof modules_UIKit_Glass_swift - 1},
    {"modules/UIKit/Handover.swift", modules_UIKit_Handover_swift, sizeof modules_UIKit_Handover_swift - 1},
    {"modules/UIKit/Handwriting.swift", modules_UIKit_Handwriting_swift, sizeof modules_UIKit_Handwriting_swift - 1},
    {"modules/UIKit/HardEvents.swift", modules_UIKit_HardEvents_swift, sizeof modules_UIKit_HardEvents_swift - 1},
    {"modules/UIKit/Heights.swift", modules_UIKit_Heights_swift, sizeof modules_UIKit_Heights_swift - 1},
    {"modules/UIKit/Html.swift", modules_UIKit_Html_swift, sizeof modules_UIKit_Html_swift - 1},
    {"modules/UIKit/HtmlStyles.swift", modules_UIKit_HtmlStyles_swift, sizeof modules_UIKit_HtmlStyles_swift - 1},
    {"modules/UIKit/HtmlTables.swift", modules_UIKit_HtmlTables_swift, sizeof modules_UIKit_HtmlTables_swift - 1},
    {"modules/UIKit/HtmlText.swift", modules_UIKit_HtmlText_swift, sizeof modules_UIKit_HtmlText_swift - 1},
    {"modules/UIKit/Ink.swift", modules_UIKit_Ink_swift, sizeof modules_UIKit_Ink_swift - 1},
    {"modules/UIKit/Interactions.swift", modules_UIKit_Interactions_swift, sizeof modules_UIKit_Interactions_swift - 1},
    {"modules/UIKit/Invalidating.swift", modules_UIKit_Invalidating_swift, sizeof modules_UIKit_Invalidating_swift - 1},
    {"modules/UIKit/KeyMoves.swift", modules_UIKit_KeyMoves_swift, sizeof modules_UIKit_KeyMoves_swift - 1},
    {"modules/UIKit/KeyTongues.swift", modules_UIKit_KeyTongues_swift, sizeof modules_UIKit_KeyTongues_swift - 1},
    {"modules/UIKit/Keyboard.swift", modules_UIKit_Keyboard_swift, sizeof modules_UIKit_Keyboard_swift - 1},
    {"modules/UIKit/LayoutSpecs.swift", modules_UIKit_LayoutSpecs_swift, sizeof modules_UIKit_LayoutSpecs_swift - 1},
    {"modules/UIKit/Lines.swift", modules_UIKit_Lines_swift, sizeof modules_UIKit_Lines_swift - 1},
    {"modules/UIKit/Looks.swift", modules_UIKit_Looks_swift, sizeof modules_UIKit_Looks_swift - 1},
    {"modules/UIKit/MainLoop.swift", modules_UIKit_MainLoop_swift, sizeof modules_UIKit_MainLoop_swift - 1},
    {"modules/UIKit/Marked.swift", modules_UIKit_Marked_swift, sizeof modules_UIKit_Marked_swift - 1},
    {"modules/UIKit/Melting.swift", modules_UIKit_Melting_swift, sizeof modules_UIKit_Melting_swift - 1},
    {"modules/UIKit/MenuMore.swift", modules_UIKit_MenuMore_swift, sizeof modules_UIKit_MenuMore_swift - 1},
    {"modules/UIKit/Menus.swift", modules_UIKit_Menus_swift, sizeof modules_UIKit_Menus_swift - 1},
    {"modules/UIKit/Messages.swift", modules_UIKit_Messages_swift, sizeof modules_UIKit_Messages_swift - 1},
    {"modules/UIKit/MessagesAccessibility.swift", modules_UIKit_MessagesAccessibility_swift, sizeof modules_UIKit_MessagesAccessibility_swift - 1},
    {"modules/UIKit/Months.swift", modules_UIKit_Months_swift, sizeof modules_UIKit_Months_swift - 1},
    {"modules/UIKit/OldAlerts.swift", modules_UIKit_OldAlerts_swift, sizeof modules_UIKit_OldAlerts_swift - 1},
    {"modules/UIKit/OldNames.swift", modules_UIKit_OldNames_swift, sizeof modules_UIKit_OldNames_swift - 1},
    {"modules/UIKit/OlderNames.swift", modules_UIKit_OlderNames_swift, sizeof modules_UIKit_OlderNames_swift - 1},
    {"modules/UIKit/OpenApp.swift", modules_UIKit_OpenApp_swift, sizeof modules_UIKit_OpenApp_swift - 1},
    {"modules/UIKit/OwnDocuments.swift", modules_UIKit_OwnDocuments_swift, sizeof modules_UIKit_OwnDocuments_swift - 1},
    {"modules/UIKit/PageProgress.swift", modules_UIKit_PageProgress_swift, sizeof modules_UIKit_PageProgress_swift - 1},
    {"modules/UIKit/Pages.swift", modules_UIKit_Pages_swift, sizeof modules_UIKit_Pages_swift - 1},
    {"modules/UIKit/Paper.swift", modules_UIKit_Paper_swift, sizeof modules_UIKit_Paper_swift - 1},
    {"modules/UIKit/PasteValues.swift", modules_UIKit_PasteValues_swift, sizeof modules_UIKit_PasteValues_swift - 1},
    {"modules/UIKit/Pasting.swift", modules_UIKit_Pasting_swift, sizeof modules_UIKit_Pasting_swift - 1},
    {"modules/UIKit/PencilNames.swift", modules_UIKit_PencilNames_swift, sizeof modules_UIKit_PencilNames_swift - 1},
    {"modules/UIKit/PictureLibrary.swift", modules_UIKit_PictureLibrary_swift, sizeof modules_UIKit_PictureLibrary_swift - 1},
    {"modules/UIKit/Pictures.swift", modules_UIKit_Pictures_swift, sizeof modules_UIKit_Pictures_swift - 1},
    {"modules/UIKit/Pinching.swift", modules_UIKit_Pinching_swift, sizeof modules_UIKit_Pinching_swift - 1},
    {"modules/UIKit/PrinterNames.swift", modules_UIKit_PrinterNames_swift, sizeof modules_UIKit_PrinterNames_swift - 1},
    {"modules/UIKit/Printing.swift", modules_UIKit_Printing_swift, sizeof modules_UIKit_Printing_swift - 1},
    {"modules/UIKit/Pulling.swift", modules_UIKit_Pulling_swift, sizeof modules_UIKit_Pulling_swift - 1},
    {"modules/UIKit/References.swift", modules_UIKit_References_swift, sizeof modules_UIKit_References_swift - 1},
    {"modules/UIKit/RowDrag.swift", modules_UIKit_RowDrag_swift, sizeof modules_UIKit_RowDrag_swift - 1},
    {"modules/UIKit/RowFingers.swift", modules_UIKit_RowFingers_swift, sizeof modules_UIKit_RowFingers_swift - 1},
    {"modules/UIKit/RowMenus.swift", modules_UIKit_RowMenus_swift, sizeof modules_UIKit_RowMenus_swift - 1},
    {"modules/UIKit/RowSide.swift", modules_UIKit_RowSide_swift, sizeof modules_UIKit_RowSide_swift - 1},
    {"modules/UIKit/RowSizes.swift", modules_UIKit_RowSizes_swift, sizeof modules_UIKit_RowSizes_swift - 1},
    {"modules/UIKit/Rtf.swift", modules_UIKit_Rtf_swift, sizeof modules_UIKit_Rtf_swift - 1},
    {"modules/UIKit/Scenes.swift", modules_UIKit_Scenes_swift, sizeof modules_UIKit_Scenes_swift - 1},
    {"modules/UIKit/ScenesMore.swift", modules_UIKit_ScenesMore_swift, sizeof modules_UIKit_ScenesMore_swift - 1},
    {"modules/UIKit/ScreensMore.swift", modules_UIKit_ScreensMore_swift, sizeof modules_UIKit_ScreensMore_swift - 1},
    {"modules/UIKit/Scroll.swift", modules_UIKit_Scroll_swift, sizeof modules_UIKit_Scroll_swift - 1},
    {"modules/UIKit/Search.swift", modules_UIKit_Search_swift, sizeof modules_UIKit_Search_swift - 1},
    {"modules/UIKit/SearchTokens.swift", modules_UIKit_SearchTokens_swift, sizeof modules_UIKit_SearchTokens_swift - 1},
    {"modules/UIKit/Segments.swift", modules_UIKit_Segments_swift, sizeof modules_UIKit_Segments_swift - 1},
    {"modules/UIKit/Shapes.swift", modules_UIKit_Shapes_swift, sizeof modules_UIKit_Shapes_swift - 1},
    {"modules/UIKit/ShareSheet.swift", modules_UIKit_ShareSheet_swift, sizeof modules_UIKit_ShareSheet_swift - 1},
    {"modules/UIKit/Sheets.swift", modules_UIKit_Sheets_swift, sizeof modules_UIKit_Sheets_swift - 1},
    {"modules/UIKit/Shells.swift", modules_UIKit_Shells_swift, sizeof modules_UIKit_Shells_swift - 1},
    {"modules/UIKit/Shortcuts.swift", modules_UIKit_Shortcuts_swift, sizeof modules_UIKit_Shortcuts_swift - 1},
    {"modules/UIKit/SideIndex.swift", modules_UIKit_SideIndex_swift, sizeof modules_UIKit_SideIndex_swift - 1},
    {"modules/UIKit/Slider.swift", modules_UIKit_Slider_swift, sizeof modules_UIKit_Slider_swift - 1},
    {"modules/UIKit/SmallControls.swift", modules_UIKit_SmallControls_swift, sizeof modules_UIKit_SmallControls_swift - 1},
    {"modules/UIKit/Smaller.swift", modules_UIKit_Smaller_swift, sizeof modules_UIKit_Smaller_swift - 1},
    {"modules/UIKit/Solver.swift", modules_UIKit_Solver_swift, sizeof modules_UIKit_Solver_swift - 1},
    {"modules/UIKit/Split.swift", modules_UIKit_Split_swift, sizeof modules_UIKit_Split_swift - 1},
    {"modules/UIKit/Springs.swift", modules_UIKit_Springs_swift, sizeof modules_UIKit_Springs_swift - 1},
    {"modules/UIKit/Stack.swift", modules_UIKit_Stack_swift, sizeof modules_UIKit_Stack_swift - 1},
    {"modules/UIKit/Status.swift", modules_UIKit_Status_swift, sizeof modules_UIKit_Status_swift - 1},
    {"modules/UIKit/Sums.swift", modules_UIKit_Sums_swift, sizeof modules_UIKit_Sums_swift - 1},
    {"modules/UIKit/SymbolEffects.swift", modules_UIKit_SymbolEffects_swift, sizeof modules_UIKit_SymbolEffects_swift - 1},
    {"modules/UIKit/SymbolLaw.swift", modules_UIKit_SymbolLaw_swift, sizeof modules_UIKit_SymbolLaw_swift - 1},
    {"modules/UIKit/SymbolMoves.swift", modules_UIKit_SymbolMoves_swift, sizeof modules_UIKit_SymbolMoves_swift - 1},
    {"modules/UIKit/SymbolNames.swift", modules_UIKit_SymbolNames_swift, sizeof modules_UIKit_SymbolNames_swift - 1},
    {"modules/UIKit/SymbolPaint.swift", modules_UIKit_SymbolPaint_swift, sizeof modules_UIKit_SymbolPaint_swift - 1},
    {"modules/UIKit/SymbolParts.swift", modules_UIKit_SymbolParts_swift, sizeof modules_UIKit_SymbolParts_swift - 1},
    {"modules/UIKit/SymbolTemplate.swift", modules_UIKit_SymbolTemplate_swift, sizeof modules_UIKit_SymbolTemplate_swift - 1},
    {"modules/UIKit/SymbolWords.swift", modules_UIKit_SymbolWords_swift, sizeof modules_UIKit_SymbolWords_swift - 1},
    {"modules/UIKit/SymbolWriting.swift", modules_UIKit_SymbolWriting_swift, sizeof modules_UIKit_SymbolWriting_swift - 1},
    {"modules/UIKit/Symbols.swift", modules_UIKit_Symbols_swift, sizeof modules_UIKit_Symbols_swift - 1},
    {"modules/UIKit/SystemAsks.swift", modules_UIKit_SystemAsks_swift, sizeof modules_UIKit_SystemAsks_swift - 1},
    {"modules/UIKit/SystemMore.swift", modules_UIKit_SystemMore_swift, sizeof modules_UIKit_SystemMore_swift - 1},
    {"modules/UIKit/TabMore.swift", modules_UIKit_TabMore_swift, sizeof modules_UIKit_TabMore_swift - 1},
    {"modules/UIKit/Table.swift", modules_UIKit_Table_swift, sizeof modules_UIKit_Table_swift - 1},
    {"modules/UIKit/TableChanges.swift", modules_UIKit_TableChanges_swift, sizeof modules_UIKit_TableChanges_swift - 1},
    {"modules/UIKit/TableFar.swift", modules_UIKit_TableFar_swift, sizeof modules_UIKit_TableFar_swift - 1},
    {"modules/UIKit/TableTold.swift", modules_UIKit_TableTold_swift, sizeof modules_UIKit_TableTold_swift - 1},
    {"modules/UIKit/Tables.swift", modules_UIKit_Tables_swift, sizeof modules_UIKit_Tables_swift - 1},
    {"modules/UIKit/Tabs.swift", modules_UIKit_Tabs_swift, sizeof modules_UIKit_Tabs_swift - 1},
    {"modules/UIKit/Text.swift", modules_UIKit_Text_swift, sizeof modules_UIKit_Text_swift - 1},
    {"modules/UIKit/TextChecker.swift", modules_UIKit_TextChecker_swift, sizeof modules_UIKit_TextChecker_swift - 1},
    {"modules/UIKit/TextDrag.swift", modules_UIKit_TextDrag_swift, sizeof modules_UIKit_TextDrag_swift - 1},
    {"modules/UIKit/TextDrop.swift", modules_UIKit_TextDrop_swift, sizeof modules_UIKit_TextDrop_swift - 1},
    {"modules/UIKit/TextFormatting.swift", modules_UIKit_TextFormatting_swift, sizeof modules_UIKit_TextFormatting_swift - 1},
    {"modules/UIKit/TextInput.swift", modules_UIKit_TextInput_swift, sizeof modules_UIKit_TextInput_swift - 1},
    {"modules/UIKit/TextInteraction.swift", modules_UIKit_TextInteraction_swift, sizeof modules_UIKit_TextInteraction_swift - 1},
    {"modules/UIKit/TextItems.swift", modules_UIKit_TextItems_swift, sizeof modules_UIKit_TextItems_swift - 1},
    {"modules/UIKit/TextNames.swift", modules_UIKit_TextNames_swift, sizeof modules_UIKit_TextNames_swift - 1},
    {"modules/UIKit/TextScope.swift", modules_UIKit_TextScope_swift, sizeof modules_UIKit_TextScope_swift - 1},
    {"modules/UIKit/Things.swift", modules_UIKit_Things_swift, sizeof modules_UIKit_Things_swift - 1},
    {"modules/UIKit/Ties.swift", modules_UIKit_Ties_swift, sizeof modules_UIKit_Ties_swift - 1},
    {"modules/UIKit/Traits.swift", modules_UIKit_Traits_swift, sizeof modules_UIKit_Traits_swift - 1},
    {"modules/UIKit/Transitions.swift", modules_UIKit_Transitions_swift, sizeof modules_UIKit_Transitions_swift - 1},
    {"modules/UIKit/Turning.swift", modules_UIKit_Turning_swift, sizeof modules_UIKit_Turning_swift - 1},
    {"modules/UIKit/Unavailable.swift", modules_UIKit_Unavailable_swift, sizeof modules_UIKit_Unavailable_swift - 1},
    {"modules/UIKit/UpdateLink.swift", modules_UIKit_UpdateLink_swift, sizeof modules_UIKit_UpdateLink_swift - 1},
    {"modules/UIKit/Updates.swift", modules_UIKit_Updates_swift, sizeof modules_UIKit_Updates_swift - 1},
    {"modules/UIKit/Values.swift", modules_UIKit_Values_swift, sizeof modules_UIKit_Values_swift - 1},
    {"modules/UIKit/Vectors.swift", modules_UIKit_Vectors_swift, sizeof modules_UIKit_Vectors_swift - 1},
    {"modules/UIKit/Veils.swift", modules_UIKit_Veils_swift, sizeof modules_UIKit_Veils_swift - 1},
    {"modules/UIKit/View.swift", modules_UIKit_View_swift, sizeof modules_UIKit_View_swift - 1},
    {"modules/UIKit/ViewMore.swift", modules_UIKit_ViewMore_swift, sizeof modules_UIKit_ViewMore_swift - 1},
    {"modules/UIKit/Viewports.swift", modules_UIKit_Viewports_swift, sizeof modules_UIKit_Viewports_swift - 1},
    {"modules/UIKit/VisualFormat.swift", modules_UIKit_VisualFormat_swift, sizeof modules_UIKit_VisualFormat_swift - 1},
    {"modules/UIKit/Wheels.swift", modules_UIKit_Wheels_swift, sizeof modules_UIKit_Wheels_swift - 1},
    {"modules/UIKit/WritingTools.swift", modules_UIKit_WritingTools_swift, sizeof modules_UIKit_WritingTools_swift - 1},
    {"modules/UIKit/ZoomTurn.swift", modules_UIKit_ZoomTurn_swift, sizeof modules_UIKit_ZoomTurn_swift - 1},
    {"modules/UIKit/Zooming.swift", modules_UIKit_Zooming_swift, sizeof modules_UIKit_Zooming_swift - 1},
    {"modules/UniformTypeIdentifiers/UTType.swift", modules_UniformTypeIdentifiers_UTType_swift, sizeof modules_UniformTypeIdentifiers_UTType_swift - 1},
    {"modules/UserNotifications/UserNotifications.swift", modules_UserNotifications_UserNotifications_swift, sizeof modules_UserNotifications_UserNotifications_swift - 1},
    {"modules/UserNotificationsUI/UserNotificationsUI.swift", modules_UserNotificationsUI_UserNotificationsUI_swift, sizeof modules_UserNotificationsUI_UserNotificationsUI_swift - 1},
    {"modules/VideoSubscriberAccount/VideoSubscriberAccount.swift", modules_VideoSubscriberAccount_VideoSubscriberAccount_swift, sizeof modules_VideoSubscriberAccount_VideoSubscriberAccount_swift - 1},
    {"modules/VideoToolbox/VideoToolbox.swift", modules_VideoToolbox_VideoToolbox_swift, sizeof modules_VideoToolbox_VideoToolbox_swift - 1},
    {"modules/Vision/Requests.swift", modules_Vision_Requests_swift, sizeof modules_Vision_Requests_swift - 1},
    {"modules/Vision/Vision.swift", modules_Vision_Vision_swift, sizeof modules_Vision_Vision_swift - 1},
    {"modules/VisionKit/VisionKit.swift", modules_VisionKit_VisionKit_swift, sizeof modules_VisionKit_VisionKit_swift - 1},
    {"modules/WatchConnectivity/WatchConnectivity.swift", modules_WatchConnectivity_WatchConnectivity_swift, sizeof modules_WatchConnectivity_WatchConnectivity_swift - 1},
    {"modules/WeatherKit/WeatherKit.swift", modules_WeatherKit_WeatherKit_swift, sizeof modules_WeatherKit_WeatherKit_swift - 1},
    {"modules/WebKit/Challenges.swift", modules_WebKit_Challenges_swift, sizeof modules_WebKit_Challenges_swift - 1},
    {"modules/WebKit/Choices.swift", modules_WebKit_Choices_swift, sizeof modules_WebKit_Choices_swift - 1},
    {"modules/WebKit/Detecting.swift", modules_WebKit_Detecting_swift, sizeof modules_WebKit_Detecting_swift - 1},
    {"modules/WebKit/Downloads.swift", modules_WebKit_Downloads_swift, sizeof modules_WebKit_Downloads_swift - 1},
    {"modules/WebKit/Filling.swift", modules_WebKit_Filling_swift, sizeof modules_WebKit_Filling_swift - 1},
    {"modules/WebKit/Films.swift", modules_WebKit_Films_swift, sizeof modules_WebKit_Films_swift - 1},
    {"modules/WebKit/Finding.swift", modules_WebKit_Finding_swift, sizeof modules_WebKit_Finding_swift - 1},
    {"modules/WebKit/Heard.swift", modules_WebKit_Heard_swift, sizeof modules_WebKit_Heard_swift - 1},
    {"modules/WebKit/Holding.swift", modules_WebKit_Holding_swift, sizeof modules_WebKit_Holding_swift - 1},
    {"modules/WebKit/Pages.swift", modules_WebKit_Pages_swift, sizeof modules_WebKit_Pages_swift - 1},
    {"modules/WebKit/Paper.swift", modules_WebKit_Paper_swift, sizeof modules_WebKit_Paper_swift - 1},
    {"modules/WebKit/Rules.swift", modules_WebKit_Rules_swift, sizeof modules_WebKit_Rules_swift - 1},
    {"modules/WebKit/Showing.swift", modules_WebKit_Showing_swift, sizeof modules_WebKit_Showing_swift - 1},
    {"modules/WebKit/Stores.swift", modules_WebKit_Stores_swift, sizeof modules_WebKit_Stores_swift - 1},
    {"modules/WebKit/Swiping.swift", modules_WebKit_Swiping_swift, sizeof modules_WebKit_Swiping_swift - 1},
    {"modules/WebKit/WebKit.swift", modules_WebKit_WebKit_swift, sizeof modules_WebKit_WebKit_swift - 1},
    {"modules/WebKit/WebView.swift", modules_WebKit_WebView_swift, sizeof modules_WebKit_WebView_swift - 1},
    {"modules/WebKit/Wire.swift", modules_WebKit_Wire_swift, sizeof modules_WebKit_Wire_swift - 1},
    {"modules/WebRTC/WebRTC.swift", modules_WebRTC_WebRTC_swift, sizeof modules_WebRTC_WebRTC_swift - 1},
    {"modules/WidgetKit/Views.swift", modules_WidgetKit_Views_swift, sizeof modules_WidgetKit_Views_swift - 1},
    {"modules/WidgetKit/Widgets.swift", modules_WidgetKit_Widgets_swift, sizeof modules_WidgetKit_Widgets_swift - 1},
    {"modules/WorkoutKit/WorkoutKit.swift", modules_WorkoutKit_WorkoutKit_swift, sizeof modules_WorkoutKit_WorkoutKit_swift - 1},
    {"modules/XCTest/Assertions.swift", modules_XCTest_Assertions_swift, sizeof modules_XCTest_Assertions_swift - 1},
    {"modules/XCTest/Issues.swift", modules_XCTest_Issues_swift, sizeof modules_XCTest_Issues_swift - 1},
    {"modules/XCTest/Measuring.swift", modules_XCTest_Measuring_swift, sizeof modules_XCTest_Measuring_swift - 1},
    {"modules/XCTest/Suites.swift", modules_XCTest_Suites_swift, sizeof modules_XCTest_Suites_swift - 1},
    {"modules/XCTest/Waiting.swift", modules_XCTest_Waiting_swift, sizeof modules_XCTest_Waiting_swift - 1},
    {"modules/XCTest/XCTest.swift", modules_XCTest_XCTest_swift, sizeof modules_XCTest_XCTest_swift - 1},
    {"modules/XCUIAutomation/Application.swift", modules_XCUIAutomation_Application_swift, sizeof modules_XCUIAutomation_Application_swift - 1},
    {"modules/XCUIAutomation/Audits.swift", modules_XCUIAutomation_Audits_swift, sizeof modules_XCUIAutomation_Audits_swift - 1},
    {"modules/XCUIAutomation/Elements.swift", modules_XCUIAutomation_Elements_swift, sizeof modules_XCUIAutomation_Elements_swift - 1},
    {"modules/XCUIAutomation/Home.swift", modules_XCUIAutomation_Home_swift, sizeof modules_XCUIAutomation_Home_swift - 1},
    {"modules/XCUIAutomation/Interruptions.swift", modules_XCUIAutomation_Interruptions_swift, sizeof modules_XCUIAutomation_Interruptions_swift - 1},
    {"modules/XCUIAutomation/Location.swift", modules_XCUIAutomation_Location_swift, sizeof modules_XCUIAutomation_Location_swift - 1},
    {"modules/_AVFoundation_RealityKit/Films.swift", modules__AVFoundation_RealityKit_Films_swift, sizeof modules__AVFoundation_RealityKit_Films_swift - 1},
    {"modules/_Charts_Spatial/Angles.swift", modules__Charts_Spatial_Angles_swift, sizeof modules__Charts_Spatial_Angles_swift - 1},
    {"modules/_CloudKit_UIKit/Sharing.swift", modules__CloudKit_UIKit_Sharing_swift, sizeof modules__CloudKit_UIKit_Sharing_swift - 1},
    {"modules/_Contacts_CoreLocation/Placemarks.swift", modules__Contacts_CoreLocation_Placemarks_swift, sizeof modules__Contacts_CoreLocation_Placemarks_swift - 1},
    {"modules/_Contacts_MapKit/Placemarks.swift", modules__Contacts_MapKit_Placemarks_swift, sizeof modules__Contacts_MapKit_Placemarks_swift - 1},
    {"modules/_Contacts_UIKit/Icon.swift", modules__Contacts_UIKit_Icon_swift, sizeof modules__Contacts_UIKit_Icon_swift - 1},
    {"modules/_CoreData_CloudKit/Shared.swift", modules__CoreData_CloudKit_Shared_swift, sizeof modules__CoreData_CloudKit_Shared_swift - 1},
    {"modules/_CoreData_CoreSpotlight/Exporter.swift", modules__CoreData_CoreSpotlight_Exporter_swift, sizeof modules__CoreData_CoreSpotlight_Exporter_swift - 1},
    {"modules/_CoreData_SwiftUI/Fetching.swift", modules__CoreData_SwiftUI_Fetching_swift, sizeof modules__CoreData_SwiftUI_Fetching_swift - 1},
    {"modules/_CoreData_UIKit/ManagedDocument.swift", modules__CoreData_UIKit_ManagedDocument_swift, sizeof modules__CoreData_UIKit_ManagedDocument_swift - 1},
    {"modules/_CoreLocation_UIKit/Headings.swift", modules__CoreLocation_UIKit_Headings_swift, sizeof modules__CoreLocation_UIKit_Headings_swift - 1},
    {"modules/_CoreLocation_UserNotifications/Places.swift", modules__CoreLocation_UserNotifications_Places_swift, sizeof modules__CoreLocation_UserNotifications_Places_swift - 1},
    {"modules/_CoreML_Vision/Models.swift", modules__CoreML_Vision_Models_swift, sizeof modules__CoreML_Vision_Models_swift - 1},
    {"modules/_CoreNFC_UIKit/Opens.swift", modules__CoreNFC_UIKit_Opens_swift, sizeof modules__CoreNFC_UIKit_Opens_swift - 1},
    {"modules/_CoreSpotlight_FoundationModels/Tool.swift", modules__CoreSpotlight_FoundationModels_Tool_swift, sizeof modules__CoreSpotlight_FoundationModels_Tool_swift - 1},
    {"modules/_EventKit_MapKit/Locations.swift", modules__EventKit_MapKit_Locations_swift, sizeof modules__EventKit_MapKit_Locations_swift - 1},
    {"modules/_GameController_UIKit/Opens.swift", modules__GameController_UIKit_Opens_swift, sizeof modules__GameController_UIKit_Opens_swift - 1},
    {"modules/_Intents_UserNotifications/Messages.swift", modules__Intents_UserNotifications_Messages_swift, sizeof modules__Intents_UserNotifications_Messages_swift - 1},
    {"modules/_Metal_SpriteKit/Renderer.swift", modules__Metal_SpriteKit_Renderer_swift, sizeof modules__Metal_SpriteKit_Renderer_swift - 1},
    {"modules/_ModelIO_SceneKit/Bridges.swift", modules__ModelIO_SceneKit_Bridges_swift, sizeof modules__ModelIO_SceneKit_Bridges_swift - 1},
    {"modules/_PassKit_SwiftUI/Buttons.swift", modules__PassKit_SwiftUI_Buttons_swift, sizeof modules__PassKit_SwiftUI_Buttons_swift - 1},
    {"modules/_RealityKit_SwiftUI/RealityView.swift", modules__RealityKit_SwiftUI_RealityView_swift, sizeof modules__RealityKit_SwiftUI_RealityView_swift - 1},
    {"modules/_SceneKit_SwiftUI/SceneView.swift", modules__SceneKit_SwiftUI_SceneView_swift, sizeof modules__SceneKit_SwiftUI_SceneView_swift - 1},
    {"modules/_SpriteKit_SwiftUI/SpriteView.swift", modules__SpriteKit_SwiftUI_SpriteView_swift, sizeof modules__SpriteKit_SwiftUI_SpriteView_swift - 1},
    {"modules/_SwiftData_SwiftUI/Query.swift", modules__SwiftData_SwiftUI_Query_swift, sizeof modules__SwiftData_SwiftUI_Query_swift - 1},
    {"modules/_Translation_SwiftUI/Asking.swift", modules__Translation_SwiftUI_Asking_swift, sizeof modules__Translation_SwiftUI_Asking_swift - 1},
    {"modules/_UIKit_UserNotifications/Scenes.swift", modules__UIKit_UserNotifications_Scenes_swift, sizeof modules__UIKit_UserNotifications_Scenes_swift - 1},
};

size_t ios_library_count(void) { return sizeof files / sizeof *files; }

const uint8_t *ios_library_name(size_t which, size_t *length) {
  if (which >= ios_library_count()) return NULL;
  *length = strlen(files[which].name);
  return (const uint8_t *)files[which].name;
}

uint64_t ios_library_place(size_t which) { return which < ios_library_count() ? (uint64_t)files[which].text : 0; }

const uint8_t *ios_library_text(size_t which, size_t *length) {
  if (which >= ios_library_count()) return NULL;
  *length = files[which].length;
  return files[which].text;
}

// Generated code - do not modify by hand
// ignore_for_file: lines_longer_than_80_chars


/// Score API
/// Version 1.0.0
/// API to manage sheet music.
/// 
/// A score is a MusicXML document plus the metadata that is extracted from it
/// when it is uploaded, and that an editor can correct afterwards, in the
/// document and the listing at once. The document itself is written and read
/// as MusicXML; everything else is JSON.
/// 
/// This document is the outline. It says which paths exist and points at the
/// file that describes each of them. What a path is, is written down with that
/// path: one directory per endpoint under `endpoints/`, holding the methods it
/// answers to and the bodies those methods read and write. What more than one
/// endpoint uses sits above them, a directory per kind: `parameters/`,
/// `responses/`, `schemas/`, and how a caller proves who they are in
/// `security/`.
/// 
///
/// License: none
/// SPDX Identifier: none
///
/// Security Schemes:
/// - OAuth2: An access token of the OIDC provider the server is configured against, sent as
/// `Authorization: Bearer {token}`.
/// 
///   Authorization URL: https://auth.wvl.app/oauth/authorize
///   Token URL: https://auth.wvl.app/oauth/token
///   Scopes: score_viewer, score_editor


library;

export 'src/api_client/collections_api.dart';
export 'src/api_client/health_api.dart';
export 'src/api_client/scores_api.dart';
export 'src/api_client/sets_api.dart';
export 'src/api_client/sounds_api.dart';
export 'src/model/collection.dart';
export 'src/model/collection_entry.dart';
export 'src/model/cover_image.dart';
export 'src/model/deleted_resource.dart';
export 'src/model/deleted_scores.dart';
export 'src/model/entry_view.dart';
export 'src/model/get_collections_response.dart';
export 'src/model/get_scores_response.dart';
export 'src/model/get_sets_response.dart';
export 'src/model/get_sounds_response.dart';
export 'src/model/listed_collection.dart';
export 'src/model/listed_score.dart';
export 'src/model/listed_set.dart';
export 'src/model/musicxml.dart';
export 'src/model/poster_image.dart';
export 'src/model/problem_details.dart';
export 'src/model/problem_details_error_code_model.dart';
export 'src/model/recalculation.dart';
export 'src/model/recalculation_state_model.dart';
export 'src/model/score.dart';
export 'src/model/score_creators_model.dart';
export 'src/model/score_movement_model.dart';
export 'src/model/score_work_model.dart';
export 'src/model/set.dart';
export 'src/model/set_entry.dart';
export 'src/model/set_entry_annotations.dart';
export 'src/model/sound.dart';
export 'src/model/sound_credit.dart';
export 'src/model/stroke.dart';
export 'src/model/titled_resource.dart';
export 'src/model/write_collection.dart';
export 'src/model/write_collection_entry.dart';
export 'src/model/write_entry_view.dart';
export 'src/model/write_score_metadata.dart';
export 'src/model/write_score_metadata_before_creators_model.dart';
export 'src/model/write_score_metadata_before_model.dart';
export 'src/model/write_score_metadata_before_movement_model.dart';
export 'src/model/write_score_metadata_before_work_model.dart';
export 'src/model/write_score_metadata_creators_model.dart';
export 'src/model/write_score_metadata_movement_model.dart';
export 'src/model/write_score_metadata_work_model.dart';
export 'src/model/write_set.dart';
export 'src/model/write_set_entry.dart';
export 'src/request_body/collections_collection_id_cover_put_body_request_body.dart';
export 'src/request_body/scores_score_id_put_body_request_body.dart';
export 'src/request_body/sets_set_id_poster_put_body_request_body.dart';
export 'src/response/collections_collection_id_cover_get200_response.dart';
export 'src/response/collections_collection_id_cover_get304_response.dart';
export 'src/response/collections_collection_id_cover_put204_response.dart';
export 'src/response/scores_metadata_recalculations_post202_response.dart';
export 'src/response/scores_score_id_get200_response.dart';
export 'src/response/sets_set_id_poster_get200_response.dart';
export 'src/response/sets_set_id_poster_get304_response.dart';
export 'src/response/sets_set_id_poster_put204_response.dart';
export 'src/response/sounds_sound_name_get200_response.dart';
export 'src/response/sounds_sound_name_get304_response.dart';
export 'src/response_wrapper/delete_collection_cover_response.dart';
export 'src/response_wrapper/delete_collection_entry_response.dart';
export 'src/response_wrapper/delete_collection_favourite_response.dart';
export 'src/response_wrapper/delete_collection_response.dart';
export 'src/response_wrapper/delete_score_favourite_response.dart';
export 'src/response_wrapper/delete_score_response.dart';
export 'src/response_wrapper/delete_set_entry_response.dart';
export 'src/response_wrapper/delete_set_favourite_response.dart';
export 'src/response_wrapper/delete_set_poster_response.dart';
export 'src/response_wrapper/delete_set_response.dart';
export 'src/response_wrapper/get_collection_cover_response.dart';
export 'src/response_wrapper/get_collection_response.dart';
export 'src/response_wrapper/get_metadata_recalculation_response.dart';
export 'src/response_wrapper/get_score_response.dart';
export 'src/response_wrapper/get_set_entry_score_response.dart';
export 'src/response_wrapper/get_set_poster_response.dart';
export 'src/response_wrapper/get_set_response.dart';
export 'src/response_wrapper/get_sound_response.dart';
export 'src/response_wrapper/healthz_response.dart';
export 'src/response_wrapper/list_collections_response.dart';
export 'src/response_wrapper/list_scores_response.dart';
export 'src/response_wrapper/list_sets_response.dart';
export 'src/response_wrapper/list_sounds_response.dart';
export 'src/response_wrapper/put_collection_cover_response.dart';
export 'src/response_wrapper/put_collection_entry_response.dart';
export 'src/response_wrapper/put_collection_entry_view_response.dart';
export 'src/response_wrapper/put_collection_favourite_response.dart';
export 'src/response_wrapper/put_collection_response.dart';
export 'src/response_wrapper/put_score_favourite_response.dart';
export 'src/response_wrapper/put_score_metadata_response.dart';
export 'src/response_wrapper/put_score_response.dart';
export 'src/response_wrapper/put_set_entry_annotations_response.dart';
export 'src/response_wrapper/put_set_entry_response.dart';
export 'src/response_wrapper/put_set_entry_score_response.dart';
export 'src/response_wrapper/put_set_entry_view_response.dart';
export 'src/response_wrapper/put_set_favourite_response.dart';
export 'src/response_wrapper/put_set_poster_response.dart';
export 'src/response_wrapper/put_set_response.dart';
export 'src/response_wrapper/request_metadata_recalculation_response.dart';
export 'src/server/server.dart';

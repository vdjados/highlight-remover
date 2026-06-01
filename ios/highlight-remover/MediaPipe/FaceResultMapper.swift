import MediaPipeTasksVision

enum FaceResultMapper {
    static func landmarkPoints(from landmarks: [NormalizedLandmark]) -> [FaceLandmarkPoint] {
        landmarks.map { FaceLandmarkPoint(x: $0.x, y: $0.y, z: $0.z) }
    }
}

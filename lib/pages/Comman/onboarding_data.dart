class OnboardingData {
  final String image;
  final String title;
  final String description;

  const OnboardingData({
    required this.image,
    required this.title,
    required this.description,
  });
}

const List<OnboardingData> onboardingPages = [
  OnboardingData(
    image: 'assets/images/onboarding_1.png',
    title: 'Track Every Step',
    description:
    'Stay updated with your construction project through photos, videos, milestones, and daily site updates.',
  ),
  OnboardingData(
    image: 'assets/images/onboarding_2.png',
    title: 'Builder & Client, Connected',
    description:
    'Keep communication transparent with approvals, updates, documents, and payment information in one place.',
  ),
  OnboardingData(
    image: 'assets/images/onboarding_3.png',
    title: 'Build With Confidence',
    description:
    'Make every construction decision easier with clear progress updates and complete project transparency.',
  ),
];
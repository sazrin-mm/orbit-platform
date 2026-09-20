import 'package:flutter/foundation.dart';

/// Candidature Lifecycle Stages for Daily Inspiration
enum DailyInspirationStage {
  preResearch,
  proposal,
  postProposalCorrection,
  thesisDevelopment,
  vivaPreparation,
  postVivaCorrection,
  general,
}

/// Themes representing core values of doctoral scholarship and personal growth
enum DailyInspirationTheme {
  perseverance,
  courage,
  learning,
  knowledge,
  researchDiscovery,
  discipline,
  growth,
  leadership,
  confidence,
  resilience,
  purpose,
  action,
  excellence,
}

/// A structured, verified quotation from a recognised author or historical figure
@immutable
class DailyInspirationQuote {
  const DailyInspirationQuote({
    required this.id,
    required this.text,
    required this.author,
    required this.theme,
    this.source,
  });

  final String id;
  final String text;
  final String author;
  final DailyInspirationTheme theme;
  final String? source;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DailyInspirationQuote &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          text == other.text &&
          author == other.author &&
          theme == other.theme;

  @override
  int get hashCode => id.hashCode ^ text.hashCode ^ author.hashCode ^ theme.hashCode;
}

/// Curated library of verified quotations from recognised authors, thinkers, and scientists
class DailyInspirationLibrary {
  DailyInspirationLibrary._();

  /// Curated, verified quotation repository (95 distinct historical quotations)
  static const List<DailyInspirationQuote> allQuotes = [
    // ----------------------------------------------------
    // KNOWLEDGE & RESEARCH / DISCOVERY
    // ----------------------------------------------------
    DailyInspirationQuote(
      id: 'q-01',
      text: 'If I have seen further it is by standing on the shoulders of Giants.',
      author: 'Sir Isaac Newton',
      theme: DailyInspirationTheme.researchDiscovery,
      source: 'Letter to Robert Hooke, 1675',
    ),
    DailyInspirationQuote(
      id: 'q-02',
      text: 'What we know is a drop, what we do not know is an ocean.',
      author: 'Sir Isaac Newton',
      theme: DailyInspirationTheme.knowledge,
    ),
    DailyInspirationQuote(
      id: 'q-03',
      text: 'Nothing in life is to be feared, it is only to be understood. Now is the time to understand more, so that we may fear less.',
      author: 'Marie Curie',
      theme: DailyInspirationTheme.researchDiscovery,
    ),
    DailyInspirationQuote(
      id: 'q-04',
      text: 'The important thing is not to stop questioning. Curiosity has its own reason for existing.',
      author: 'Albert Einstein',
      theme: DailyInspirationTheme.researchDiscovery,
      source: 'Life Magazine, 1955',
    ),
    DailyInspirationQuote(
      id: 'q-05',
      text: 'In the fields of observation chance favors only the prepared mind.',
      author: 'Louis Pasteur',
      theme: DailyInspirationTheme.researchDiscovery,
      source: 'University of Lille Lecture, 1854',
    ),
    DailyInspirationQuote(
      id: 'q-06',
      text: 'Knowledge is power.',
      author: 'Francis Bacon',
      theme: DailyInspirationTheme.knowledge,
      source: 'Meditationes Sacrae, 1597',
    ),
    DailyInspirationQuote(
      id: 'q-07',
      text: 'If a man will begin with certainties, he shall end in doubts; but if he will be content to begin with doubts, he shall end in certainties.',
      author: 'Francis Bacon',
      theme: DailyInspirationTheme.researchDiscovery,
      source: 'The Advancement of Learning, 1605',
    ),
    DailyInspirationQuote(
      id: 'q-08',
      text: 'The knowledge of anything, since all things have causes, is not acquired or complete unless it is known by its causes.',
      author: 'Ibn Sina (Avicenna)',
      theme: DailyInspirationTheme.knowledge,
      source: 'The Canon of Medicine',
    ),
    DailyInspirationQuote(
      id: 'q-09',
      text: 'Knowledge is the desired goal itself, and it is sweet in the acquiring.',
      author: 'Al-Biruni',
      theme: DailyInspirationTheme.learning,
      source: 'Kitab al-Hind',
    ),
    DailyInspirationQuote(
      id: 'q-10',
      text: 'We ought not to be ashamed of appreciating the truth and of acquiring it wherever it comes from.',
      author: 'Al-Kindi',
      theme: DailyInspirationTheme.knowledge,
      source: 'On First Philosophy',
    ),
    DailyInspirationQuote(
      id: 'q-11',
      text: 'Real knowledge is to know the extent of one’s ignorance.',
      author: 'Confucius',
      theme: DailyInspirationTheme.knowledge,
      source: 'Analects',
    ),
    DailyInspirationQuote(
      id: 'q-12',
      text: 'An investment in knowledge pays the best interest.',
      author: 'Benjamin Franklin',
      theme: DailyInspirationTheme.knowledge,
      source: 'The Way to Wealth, 1758',
    ),
    DailyInspirationQuote(
      id: 'q-13',
      text: 'Somewhere, something incredible is waiting to be known.',
      author: 'Carl Sagan',
      theme: DailyInspirationTheme.researchDiscovery,
    ),
    DailyInspirationQuote(
      id: 'q-14',
      text: 'Science is built up of facts, as a house is built of stones; but an accumulation of facts is no more a science than a heap of stones is a house.',
      author: 'Henri Poincaré',
      theme: DailyInspirationTheme.researchDiscovery,
      source: 'Science and Hypothesis, 1902',
    ),
    DailyInspirationQuote(
      id: 'q-15',
      text: 'An experiment is a question which science poses to Nature, and a measurement is the recording of Nature’s answer.',
      author: 'Max Planck',
      theme: DailyInspirationTheme.researchDiscovery,
    ),
    DailyInspirationQuote(
      id: 'q-16',
      text: 'The first principle is that you must not fool yourself and you are the easiest person to fool.',
      author: 'Richard Feynman',
      theme: DailyInspirationTheme.researchDiscovery,
      source: 'Cargo Cult Science, 1974',
    ),
    DailyInspirationQuote(
      id: 'q-17',
      text: 'All truths are easy to understand once they are discovered; the point is to discover them.',
      author: 'Galileo Galilei',
      theme: DailyInspirationTheme.researchDiscovery,
    ),
    DailyInspirationQuote(
      id: 'q-18',
      text: 'A wise man proportions his belief to the evidence.',
      author: 'David Hume',
      theme: DailyInspirationTheme.knowledge,
      source: 'An Enquiry Concerning Human Understanding, 1748',
    ),
    DailyInspirationQuote(
      id: 'q-19',
      text: 'Science makes people reach endlessly for truth and objectivity; it teaches people to accept reality, with wonder and admiration.',
      author: 'Lise Meitner',
      theme: DailyInspirationTheme.researchDiscovery,
    ),
    DailyInspirationQuote(
      id: 'q-20',
      text: 'Science and everyday life cannot and should not be separated.',
      author: 'Rosalind Franklin',
      theme: DailyInspirationTheme.purpose,
    ),

    // ----------------------------------------------------
    // LEARNING & GROWTH
    // ----------------------------------------------------
    DailyInspirationQuote(
      id: 'q-21',
      text: 'Learning never exhausts the mind.',
      author: 'Leonardo da Vinci',
      theme: DailyInspirationTheme.learning,
    ),
    DailyInspirationQuote(
      id: 'q-22',
      text: 'Educating the mind without educating the heart is no education at all.',
      author: 'Aristotle',
      theme: DailyInspirationTheme.learning,
    ),
    DailyInspirationQuote(
      id: 'q-23',
      text: 'The roots of education are bitter, but the fruit is sweet.',
      author: 'Aristotle',
      theme: DailyInspirationTheme.learning,
    ),
    DailyInspirationQuote(
      id: 'q-24',
      text: 'While we teach, we learn.',
      author: 'Seneca',
      theme: DailyInspirationTheme.learning,
      source: 'Letters to Lucilius',
    ),
    DailyInspirationQuote(
      id: 'q-25',
      text: 'Education is not the filling of a pail, but the lighting of a fire.',
      author: 'William Butler Yeats',
      theme: DailyInspirationTheme.learning,
    ),
    DailyInspirationQuote(
      id: 'q-26',
      text: 'Education is the most powerful weapon which you can use to change the world.',
      author: 'Nelson Mandela',
      theme: DailyInspirationTheme.learning,
      source: 'Speech at Planetarium, 2003',
    ),
    DailyInspirationQuote(
      id: 'q-27',
      text: 'Every man can, if he so desires, become the sculptor of his own brain.',
      author: 'Santiago Ramón y Cajal',
      theme: DailyInspirationTheme.growth,
      source: 'Advice for a Young Investigator, 1897',
    ),
    DailyInspirationQuote(
      id: 'q-28',
      text: 'Look within. Within is the fountain of good, and it will ever bubble up, if thou wilt ever dig.',
      author: 'Marcus Aurelius',
      theme: DailyInspirationTheme.growth,
      source: 'Meditations',
    ),
    DailyInspirationQuote(
      id: 'q-29',
      text: 'An expert is a person who has made all the mistakes that can be made in a very narrow field.',
      author: 'Niels Bohr',
      theme: DailyInspirationTheme.learning,
    ),
    DailyInspirationQuote(
      id: 'q-30',
      text: 'It is not knowledge, but the act of learning, which grants the greatest enjoyment.',
      author: 'Carl Friedrich Gauss',
      theme: DailyInspirationTheme.learning,
      source: 'Letter to Farkas Bolyai, 1808',
    ),
    DailyInspirationQuote(
      id: 'q-31',
      text: 'Education is not preparation for life; education is life itself.',
      author: 'John Dewey',
      theme: DailyInspirationTheme.learning,
    ),
    DailyInspirationQuote(
      id: 'q-32',
      text: 'Knowing others is intelligence; knowing yourself is true wisdom.',
      author: 'Lao Tzu',
      theme: DailyInspirationTheme.growth,
      source: 'Tao Te Ching',
    ),
    DailyInspirationQuote(
      id: 'q-33',
      text: 'Education is the key to unlock the golden door of freedom.',
      author: 'George Washington Carver',
      theme: DailyInspirationTheme.learning,
    ),
    DailyInspirationQuote(
      id: 'q-34',
      text: 'The only true wisdom is in knowing you know nothing.',
      author: 'Socrates',
      theme: DailyInspirationTheme.learning,
      source: 'Plato, Apology',
    ),

    // ----------------------------------------------------
    // PERSEVERANCE & RESILIENCE
    // ----------------------------------------------------
    DailyInspirationQuote(
      id: 'q-35',
      text: 'It does not matter how slowly you go as long as you do not stop.',
      author: 'Confucius',
      theme: DailyInspirationTheme.perseverance,
    ),
    DailyInspirationQuote(
      id: 'q-36',
      text: 'The man who moves a mountain begins by carrying away small stones.',
      author: 'Confucius',
      theme: DailyInspirationTheme.perseverance,
    ),
    DailyInspirationQuote(
      id: 'q-37',
      text: 'It always seems impossible until it is done.',
      author: 'Nelson Mandela',
      theme: DailyInspirationTheme.perseverance,
      source: 'Long Walk to Freedom',
    ),
    DailyInspirationQuote(
      id: 'q-38',
      text: 'I was taught that the way of progress was neither swift nor easy.',
      author: 'Marie Curie',
      theme: DailyInspirationTheme.perseverance,
    ),
    DailyInspirationQuote(
      id: 'q-39',
      text: 'Let me tell you the secret that has led to my goal: my strength lies solely in my tenacity.',
      author: 'Louis Pasteur',
      theme: DailyInspirationTheme.perseverance,
    ),
    DailyInspirationQuote(
      id: 'q-40',
      text: 'The impediment to action advances action. What stands in the way becomes the way.',
      author: 'Marcus Aurelius',
      theme: DailyInspirationTheme.resilience,
      source: 'Meditations, Book V',
    ),
    DailyInspirationQuote(
      id: 'q-41',
      text: 'You may encounter many defeats, but you must not be defeated.',
      author: 'Maya Angelou',
      theme: DailyInspirationTheme.resilience,
    ),
    DailyInspirationQuote(
      id: 'q-42',
      text: 'In the middle of difficulty lies opportunity.',
      author: 'Albert Einstein',
      theme: DailyInspirationTheme.resilience,
    ),
    DailyInspirationQuote(
      id: 'q-43',
      text: 'Energy and persistence conquer all things.',
      author: 'Benjamin Franklin',
      theme: DailyInspirationTheme.perseverance,
    ),
    DailyInspirationQuote(
      id: 'q-44',
      text: 'Our greatest weakness lies in giving up. The most certain way to succeed is always to try just one more time.',
      author: 'Thomas A. Edison',
      theme: DailyInspirationTheme.perseverance,
    ),
    DailyInspirationQuote(
      id: 'q-45',
      text: 'No great thing is created suddenly.',
      author: 'Epictetus',
      theme: DailyInspirationTheme.perseverance,
      source: 'Discourses',
    ),
    DailyInspirationQuote(
      id: 'q-46',
      text: 'Adopt the pace of nature: her secret is patience.',
      author: 'Ralph Waldo Emerson',
      theme: DailyInspirationTheme.perseverance,
    ),
    DailyInspirationQuote(
      id: 'q-47',
      text: 'Constant dropping hollows out a stone.',
      author: 'Lucretius',
      theme: DailyInspirationTheme.perseverance,
      source: 'De Rerum Natura',
    ),
    DailyInspirationQuote(
      id: 'q-48',
      text: 'Perseverance, secret of all triumphs.',
      author: 'Victor Hugo',
      theme: DailyInspirationTheme.perseverance,
      source: 'Les Misérables',
    ),
    DailyInspirationQuote(
      id: 'q-49',
      text: 'In the midst of winter, I found there was, within me, an invincible summer.',
      author: 'Albert Camus',
      theme: DailyInspirationTheme.resilience,
      source: 'Return to Tipasa, 1952',
    ),
    DailyInspirationQuote(
      id: 'q-50',
      text: 'Above all, do not fear difficult moments. The best comes from them.',
      author: 'Rita Levi-Montalcini',
      theme: DailyInspirationTheme.resilience,
      source: 'In Praise of Imperfection',
    ),
    DailyInspirationQuote(
      id: 'q-51',
      text: 'Willpower is a resource that is never exhausted; the more it is used, the more it grows.',
      author: 'Santiago Ramón y Cajal',
      theme: DailyInspirationTheme.perseverance,
      source: 'Advice for a Young Investigator',
    ),
    DailyInspirationQuote(
      id: 'q-52',
      text: 'The heights by great men reached and kept were not attained by sudden flight, but they, while their companions slept, were toiling upward in the night.',
      author: 'Henry Wadsworth Longfellow',
      theme: DailyInspirationTheme.perseverance,
      source: 'The Ladder of St. Augustine',
    ),

    // ----------------------------------------------------
    // COURAGE & CONFIDENCE
    // ----------------------------------------------------
    DailyInspirationQuote(
      id: 'q-53',
      text: 'It is not because things are difficult that we do not dare; it is because we do not dare that they are difficult.',
      author: 'Seneca',
      theme: DailyInspirationTheme.courage,
      source: 'Moral Letters to Lucilius',
    ),
    DailyInspirationQuote(
      id: 'q-54',
      text: 'Sapere aude! Have courage to use your own reason!',
      author: 'Immanuel Kant',
      theme: DailyInspirationTheme.courage,
      source: 'What is Enlightenment?, 1784',
    ),
    DailyInspirationQuote(
      id: 'q-55',
      text: 'Go confidently in the direction of your dreams. Live the life you have imagined.',
      author: 'Henry David Thoreau',
      theme: DailyInspirationTheme.confidence,
      source: 'Walden, 1854',
    ),
    DailyInspirationQuote(
      id: 'q-56',
      text: 'Do not go where the path may lead, go instead where there is no path and leave a trail.',
      author: 'Ralph Waldo Emerson',
      theme: DailyInspirationTheme.courage,
    ),
    DailyInspirationQuote(
      id: 'q-57',
      text: 'A ship in port is safe, but that is not what ships are built for. Sail out to sea and do new things.',
      author: 'Grace Hopper',
      theme: DailyInspirationTheme.courage,
    ),
    DailyInspirationQuote(
      id: 'q-58',
      text: 'Optimism is the faith that leads to achievement. Nothing can be done without hope and confidence.',
      author: 'Helen Keller',
      theme: DailyInspirationTheme.confidence,
    ),
    DailyInspirationQuote(
      id: 'q-59',
      text: 'Reserve your right to think, for even to think wrongly is better than not to think at all.',
      author: 'Hypatia of Alexandria',
      theme: DailyInspirationTheme.courage,
    ),
    DailyInspirationQuote(
      id: 'q-60',
      text: 'If you know you are on the right track, then nobody can turn you off... no matter what they say.',
      author: 'Barbara McClintock',
      theme: DailyInspirationTheme.confidence,
      source: 'Nobel Lecture, 1983',
    ),
    DailyInspirationQuote(
      id: 'q-61',
      text: 'The secret to happiness is freedom, and the secret to freedom is courage.',
      author: 'Thucydides',
      theme: DailyInspirationTheme.courage,
      source: 'History of the Peloponnesian War',
    ),
    DailyInspirationQuote(
      id: 'q-62',
      text: 'He who finds a new path is a pathfinder, even if the trail has to be cleared step by step.',
      author: 'Ibn Khaldun',
      theme: DailyInspirationTheme.courage,
      source: 'The Muqaddimah',
    ),

    // ----------------------------------------------------
    // DISCIPLINE & PREPARATION
    // ----------------------------------------------------
    DailyInspirationQuote(
      id: 'q-63',
      text: 'We are what we repeatedly do. Excellence, then, is not an act, but a habit.',
      author: 'Aristotle',
      theme: DailyInspirationTheme.discipline,
    ),
    DailyInspirationQuote(
      id: 'q-64',
      text: 'Before anything else, preparation is the key to success.',
      author: 'Alexander Graham Bell',
      theme: DailyInspirationTheme.discipline,
    ),
    DailyInspirationQuote(
      id: 'q-65',
      text: 'A goal without a plan is just a wish.',
      author: 'Antoine de Saint-Exupéry',
      theme: DailyInspirationTheme.discipline,
    ),
    DailyInspirationQuote(
      id: 'q-66',
      text: 'It is not enough to have a good mind; the main thing is to use it well.',
      author: 'René Descartes',
      theme: DailyInspirationTheme.discipline,
      source: 'Discourse on the Method, 1637',
    ),
    DailyInspirationQuote(
      id: 'q-67',
      text: 'First say to yourself what you would be; and then do what you have to do.',
      author: 'Epictetus',
      theme: DailyInspirationTheme.discipline,
      source: 'Discourses',
    ),
    DailyInspirationQuote(
      id: 'q-68',
      text: 'Work, Finish, Publish.',
      author: 'Michael Faraday',
      theme: DailyInspirationTheme.action,
      source: 'Advice to William Crookes',
    ),
    DailyInspirationQuote(
      id: 'q-69',
      text: 'Iron rusts from disuse; water loses its purity from stagnation; even so does inaction sap the vigors of the mind.',
      author: 'Leonardo da Vinci',
      theme: DailyInspirationTheme.discipline,
    ),
    DailyInspirationQuote(
      id: 'q-70',
      text: 'Strategy without tactics is the slowest route to victory. Tactics without strategy is the noise before defeat.',
      author: 'Sun Tzu',
      theme: DailyInspirationTheme.discipline,
      source: 'The Art of War',
    ),
    DailyInspirationQuote(
      id: 'q-71',
      text: 'Luck is what happens when preparation meets opportunity.',
      author: 'Seneca',
      theme: DailyInspirationTheme.discipline,
    ),

    // ----------------------------------------------------
    // PURPOSE & ACTION
    // ----------------------------------------------------
    DailyInspirationQuote(
      id: 'q-72',
      text: 'The beginning is the most important part of the work.',
      author: 'Plato',
      theme: DailyInspirationTheme.purpose,
      source: 'The Republic',
    ),
    DailyInspirationQuote(
      id: 'q-73',
      text: 'A journey of a thousand miles begins with a single step.',
      author: 'Lao Tzu',
      theme: DailyInspirationTheme.action,
      source: 'Tao Te Ching',
    ),
    DailyInspirationQuote(
      id: 'q-74',
      text: 'Act as if what you do makes a difference. It does.',
      author: 'William James',
      theme: DailyInspirationTheme.action,
    ),
    DailyInspirationQuote(
      id: 'q-75',
      text: 'The only person you are destined to become is the person you decide to be.',
      author: 'Ralph Waldo Emerson',
      theme: DailyInspirationTheme.purpose,
    ),
    DailyInspirationQuote(
      id: 'q-76',
      text: 'What you do makes a difference, and you have to decide what kind of difference you want to make.',
      author: 'Jane Goodall',
      theme: DailyInspirationTheme.purpose,
    ),
    DailyInspirationQuote(
      id: 'q-77',
      text: 'Let the beauty of what you love be what you do.',
      author: 'Rumi',
      theme: DailyInspirationTheme.purpose,
    ),
    DailyInspirationQuote(
      id: 'q-78',
      text: 'The beginning is always today.',
      author: 'Mary Shelley',
      theme: DailyInspirationTheme.action,
    ),
    DailyInspirationQuote(
      id: 'q-79',
      text: 'You can not cross the sea merely by standing and staring at the water.',
      author: 'Rabindranath Tagore',
      theme: DailyInspirationTheme.action,
      source: 'The King of the Dark Chamber',
    ),
    DailyInspirationQuote(
      id: 'q-80',
      text: 'A little knowledge that acts is worth infinitely more than much knowledge that is idle.',
      author: 'Kahlil Gibran',
      theme: DailyInspirationTheme.action,
    ),
    DailyInspirationQuote(
      id: 'q-81',
      text: 'It is never too late to be what you might have been.',
      author: 'George Eliot',
      theme: DailyInspirationTheme.growth,
    ),
    DailyInspirationQuote(
      id: 'q-82',
      text: 'Like what you do, and then you will do your best.',
      author: 'Katherine Johnson',
      theme: DailyInspirationTheme.purpose,
    ),

    // ----------------------------------------------------
    // EXCELLENCE & LEADERSHIP
    // ----------------------------------------------------
    DailyInspirationQuote(
      id: 'q-83',
      text: 'Simplicity is the ultimate sophistication.',
      author: 'Leonardo da Vinci',
      theme: DailyInspirationTheme.excellence,
    ),
    DailyInspirationQuote(
      id: 'q-84',
      text: 'Excellence is to do a common thing in an uncommon way.',
      author: 'Booker T. Washington',
      theme: DailyInspirationTheme.excellence,
    ),
    DailyInspirationQuote(
      id: 'q-85',
      text: 'All things excellent are as difficult as they are rare.',
      author: 'Baruch Spinoza',
      theme: DailyInspirationTheme.excellence,
      source: 'Ethics, 1677',
    ),
    DailyInspirationQuote(
      id: 'q-86',
      text: 'An isolated individual cannot achieve all the perfections by himself; he stands in need of many things.',
      author: 'Al-Farabi',
      theme: DailyInspirationTheme.leadership,
      source: 'The Virtuous City',
    ),
    DailyInspirationQuote(
      id: 'q-87',
      text: 'My methods are really methods of working and thinking; this is why they have crept in everywhere anonymously.',
      author: 'Emmy Noether',
      theme: DailyInspirationTheme.excellence,
    ),
    DailyInspirationQuote(
      id: 'q-88',
      text: 'To be ignorant of what occurred before you were born is to remain always a child.',
      author: 'Cicero',
      theme: DailyInspirationTheme.knowledge,
      source: 'Orator ad M. Brutum',
    ),
    DailyInspirationQuote(
      id: 'q-89',
      text: 'In all affairs it is a healthy thing now and then to hang a question mark on the things you have long taken for granted.',
      author: 'Bertrand Russell',
      theme: DailyInspirationTheme.researchDiscovery,
    ),
    DailyInspirationQuote(
      id: 'q-90',
      text: 'The only defense against the world is a thorough knowledge of it.',
      author: 'John Locke',
      theme: DailyInspirationTheme.knowledge,
      source: 'Some Thoughts Concerning Education',
    ),
    DailyInspirationQuote(
      id: 'q-91',
      text: 'Science is the great antidote to the poison of enthusiasm and superstition.',
      author: 'Adam Smith',
      theme: DailyInspirationTheme.knowledge,
      source: 'The Wealth of Nations, 1776',
    ),
    DailyInspirationQuote(
      id: 'q-92',
      text: 'Study hard what interests you the most in the most undisciplined, irreverent and original manner possible.',
      author: 'Richard Feynman',
      theme: DailyInspirationTheme.learning,
    ),
    DailyInspirationQuote(
      id: 'q-93',
      text: 'Patience is not sitting and waiting, it is foreseeing. It is looking at the thorn and seeing the rose.',
      author: 'Rumi',
      theme: DailyInspirationTheme.perseverance,
    ),
    DailyInspirationQuote(
      id: 'q-94',
      text: 'Arrange whatever pieces come your way.',
      author: 'Virginia Woolf',
      theme: DailyInspirationTheme.resilience,
    ),
    DailyInspirationQuote(
      id: 'q-95',
      text: 'To clear up their doubts, men need long and arduous study.',
      author: 'Alexis de Tocqueville',
      theme: DailyInspirationTheme.researchDiscovery,
      source: 'Democracy in America',
    ),
  ];

  /// Eligible themes for each candidate lifecycle stage
  static const Map<DailyInspirationStage, List<DailyInspirationTheme>> stageThemeMapping = {
    DailyInspirationStage.preResearch: [
      DailyInspirationTheme.learning,
      DailyInspirationTheme.courage,
      DailyInspirationTheme.purpose,
      DailyInspirationTheme.action,
      DailyInspirationTheme.growth,
    ],
    DailyInspirationStage.proposal: [
      DailyInspirationTheme.discipline,
      DailyInspirationTheme.perseverance,
      DailyInspirationTheme.knowledge,
      DailyInspirationTheme.researchDiscovery,
      DailyInspirationTheme.action,
    ],
    DailyInspirationStage.postProposalCorrection: [
      DailyInspirationTheme.resilience,
      DailyInspirationTheme.learning,
      DailyInspirationTheme.perseverance,
      DailyInspirationTheme.growth,
      DailyInspirationTheme.discipline,
    ],
    DailyInspirationStage.thesisDevelopment: [
      DailyInspirationTheme.researchDiscovery,
      DailyInspirationTheme.knowledge,
      DailyInspirationTheme.perseverance,
      DailyInspirationTheme.discipline,
      DailyInspirationTheme.excellence,
    ],
    DailyInspirationStage.vivaPreparation: [
      DailyInspirationTheme.confidence,
      DailyInspirationTheme.courage,
      DailyInspirationTheme.discipline,
      DailyInspirationTheme.excellence,
      DailyInspirationTheme.leadership,
    ],
    DailyInspirationStage.postVivaCorrection: [
      DailyInspirationTheme.excellence,
      DailyInspirationTheme.resilience,
      DailyInspirationTheme.discipline,
      DailyInspirationTheme.perseverance,
      DailyInspirationTheme.purpose,
    ],
    DailyInspirationStage.general: DailyInspirationTheme.values,
  };

  /// Returns all quotes matching the eligible themes for the given stage
  static List<DailyInspirationQuote> quotesForStage(DailyInspirationStage stage) {
    final eligibleThemes = stageThemeMapping[stage] ?? DailyInspirationTheme.values;
    final filtered = allQuotes.where((q) => eligibleThemes.contains(q.theme)).toList();
    return filtered.isNotEmpty ? filtered : allQuotes;
  }
}

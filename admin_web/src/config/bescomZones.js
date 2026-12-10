export const DEMO_PASSWORD = '12345678';

export const BENGALURU_CHIEF_ACCOUNT = {
  id: 'BLR-HQ-00',
  role: 'CHIEF',
  title: 'Bengaluru City-Wide BESCOM Command (All Zones)',
  officer: 'Chief Engineer (O&M) — Bengaluru Metropolitan Zone',
};

export const BESCOM_DIVISIONS = [
  {
    divisionId: 'JYN',
    divisionName: 'Jayanagar BESCOM Division',
    circle: 'South Circle',
    subDivisions: [
      { id: 'BLR-JYN-01', name: 'Jayanagar 4th Block & Cool Joint Circle', lat: 12.9299, lng: 77.5838 },
      { id: 'BLR-JYN-02', name: 'Jayanagar 9th Block & East End Main Road', lat: 12.9182, lng: 77.5931 },
      { id: 'BLR-JYN-03', name: 'JP Nagar 2nd Phase & 24th Main Road', lat: 12.9096, lng: 77.5866 },
      { id: 'BLR-JYN-04', name: 'Banashankari 2nd Stage & Monotype Road', lat: 12.9255, lng: 77.5672 },
    ],
  },
  {
    divisionId: 'IND',
    divisionName: 'Indiranagar BESCOM Division',
    circle: 'East Circle',
    subDivisions: [
      { id: 'BLR-IND-01', name: 'Indiranagar 100 Feet Road & CMH Road', lat: 12.9784, lng: 77.6408 },
      { id: 'BLR-IND-02', name: 'HAL 2nd Stage & 12th Main', lat: 12.9716, lng: 77.6387 },
      { id: 'BLR-IND-03', name: 'Domlur Layout & Inner Ring Road', lat: 12.9609, lng: 77.6387 },
      { id: 'BLR-IND-04', name: 'Ulsoor Lake & Cambridge Layout', lat: 12.9776, lng: 77.6246 },
    ],
  },
  {
    divisionId: 'KRM',
    divisionName: 'Koramangala BESCOM Division',
    circle: 'South Circle',
    subDivisions: [
      { id: 'BLR-KRM-01', name: 'Koramangala 4th Block & Sony World Junction', lat: 12.9352, lng: 77.6245 },
      { id: 'BLR-KRM-02', name: 'Koramangala 8th Block & Forum Nexus Road', lat: 12.9345, lng: 77.6112 },
      { id: 'BLR-KRM-03', name: 'BTM Layout 2nd Stage & Udupi Garden Signal', lat: 12.9166, lng: 77.6101 },
      { id: 'BLR-KRM-04', name: 'Madiwala Market & Hosur Main Road', lat: 12.9226, lng: 77.6174 },
    ],
  },
  {
    divisionId: 'MLM',
    divisionName: 'Malleshwaram BESCOM Division',
    circle: 'North Circle',
    subDivisions: [
      { id: 'BLR-MLM-01', name: 'Malleshwaram 8th Cross & Sampige Road', lat: 13.0031, lng: 77.5712 },
      { id: 'BLR-MLM-02', name: 'Malleshwaram 18th Cross & Margosa Road', lat: 13.0086, lng: 77.5689 },
      { id: 'BLR-MLM-03', name: 'Sadashivanagar & Sankey Tank Bund Road', lat: 13.0075, lng: 77.5778 },
      { id: 'BLR-MLM-04', name: 'Seshadripuram & Platform Road', lat: 12.9918, lng: 77.5752 },
    ],
  },
  {
    divisionId: 'RJN',
    divisionName: 'Rajajinagar BESCOM Division',
    circle: 'West Circle',
    subDivisions: [
      { id: 'BLR-RJN-01', name: 'Rajajinagar 1st Block & Dr. Rajkumar Road', lat: 12.9982, lng: 77.5530 },
      { id: 'BLR-RJN-02', name: 'Basaveshwaranagar & 8th Main Road', lat: 12.9896, lng: 77.5418 },
      { id: 'BLR-RJN-03', name: 'Mahalakshmi Layout & Chord Road', lat: 13.0094, lng: 77.5449 },
    ],
  },
  {
    divisionId: 'WFD',
    divisionName: 'Whitefield BESCOM Division',
    circle: 'East Circle',
    subDivisions: [
      { id: 'BLR-WFD-01', name: 'ITPL Main Road & Hope Farm Junction', lat: 12.9850, lng: 77.7490 },
      { id: 'BLR-WFD-02', name: 'Brookefield & Kundalahalli Gate', lat: 12.9662, lng: 77.7168 },
      { id: 'BLR-WFD-03', name: 'Marathahalli Bridge & Outer Ring Road', lat: 12.9592, lng: 77.6974 },
      { id: 'BLR-WFD-04', name: 'Varthur Main Road & Kadugodi', lat: 12.9964, lng: 77.7614 },
    ],
  },
  {
    divisionId: 'YLK',
    divisionName: 'Yelahanka BESCOM Division',
    circle: 'North Circle',
    subDivisions: [
      { id: 'BLR-YLK-01', name: 'Yelahanka New Town & 16th A Cross', lat: 13.0977, lng: 77.5812 },
      { id: 'BLR-YLK-02', name: 'Yelahanka Old Town & BB Road', lat: 13.1007, lng: 77.5963 },
      { id: 'BLR-YLK-03', name: 'Sahakarnagar & Kodigehalli Gate', lat: 13.0623, lng: 77.5871 },
    ],
  },
  {
    divisionId: 'KNG',
    divisionName: 'Kengeri & RNSIT BESCOM Division',
    circle: 'West Circle',
    subDivisions: [
      { id: 'BLR-KNG-01', name: 'Channasandra & RNSIT Campus Main Road', lat: 12.9022, lng: 77.5186 },
      { id: 'BLR-KNG-02', name: 'RR Nagar Arch & Jawaharlal Nehru Road', lat: 12.9279, lng: 77.5194 },
      { id: 'BLR-KNG-03', name: 'Kengeri Satellite Town & Mysore Road', lat: 12.9177, lng: 77.4833 },
      { id: 'BLR-KNG-04', name: 'Uttarahalli Main Road & Turahalli Junction', lat: 12.9068, lng: 77.5412 },
    ],
  },
  {
    divisionId: 'HSR',
    divisionName: 'HSR Layout BESCOM Division',
    circle: 'South Circle',
    subDivisions: [
      { id: 'BLR-HSR-01', name: 'HSR Sector 1 & 27th Main Road', lat: 12.9121, lng: 77.6446 },
      { id: 'BLR-HSR-02', name: 'HSR Sector 2 & Parangipalya Main Road', lat: 12.9081, lng: 77.6476 },
      { id: 'BLR-HSR-03', name: 'Agara Junction & Sarjapur Outer Ring Road', lat: 12.9237, lng: 77.6518 },
    ],
  },
  {
    divisionId: 'VJN',
    divisionName: 'Vijayanagar BESCOM Division',
    circle: 'West Circle',
    subDivisions: [
      { id: 'BLR-VJN-01', name: 'Vijayanagar 1st Stage & Chord Road Service Lane', lat: 12.9719, lng: 77.5331 },
      { id: 'BLR-VJN-02', name: 'Chandra Layout & 80 Feet Road', lat: 12.9585, lng: 77.5269 },
      { id: 'BLR-VJN-03', name: 'Attiguppe & RPC Layout Main Road', lat: 12.9634, lng: 77.5356 },
    ],
  },
];

export const ALL_SUB_DIVISIONS = BESCOM_DIVISIONS.flatMap((div) =>
  div.subDivisions.map((sub) => ({
    ...sub,
    divisionId: div.divisionId,
    divisionName: div.divisionName,
    circle: div.circle,
  }))
);
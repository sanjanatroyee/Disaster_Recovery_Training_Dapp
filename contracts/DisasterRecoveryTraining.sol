// SPDX-License-Identifier: GPL-3.0
pragma solidity >=0.8.2 <0.9.0;


contract DisasterRecoveryTraining {
    // user
    address public admin;
    uint256 public userCounter;
    uint256 public nextTrainerId;
    uint256 public nextParticipantId;


    enum UserType { Admin, Participant, Trainer }
    enum TrainingInterest { first_aid, shelter_rebuild, food_safety }


    struct User {
        uint id;
        UserType user;
        string name;
        uint age;
        string gender;
        bool isRegistered;
    }


    struct Participant {
        uint id;
        string name;
        uint age;
        string gender;
        string district;
        TrainingInterest trainingInterest;
        bool hasCompletedTraining;
        bool isRegistered;
    }


    struct Trainer {
        uint id;
        string name;
        uint age;
        string gender;
        bool isRegistered;
    }


    struct TrainerSchedule {
        uint256 trainerId;
        string trainerName;
        uint256[] bookedSlots;
        string[] bookedSlotTimes;
        string[] participantNames;
    }


    struct TrainerAvailability {
        uint256 trainerId;
        string trainerName;
        uint256[] availableSlots;
        string[] availableSlotTimes;
    }


    mapping(address => User) public users;
    mapping(address => Participant) public participants;
    mapping(address => Trainer) public trainers;
    mapping(uint256 => address) public trainerIds; // trainerId => address
    mapping(uint256 => address) public participantIds; // participantId => address


    //modifier
    modifier adminOnly() {
        require(users[msg.sender].isRegistered && users[msg.sender].user == UserType.Admin,
            "Only Admin can perform this action");
        _;
    }


    modifier participantOnly() {
        require(users[msg.sender].isRegistered && users[msg.sender].user == UserType.Participant,
            "Only Participant can perform this action");
        _;
    }


    modifier trainerOnly() {
        require(users[msg.sender].isRegistered && users[msg.sender].user == UserType.Trainer,
            "Only Trainer can perform this action");
        _;
    }


    // registration
    function registerAdmin(string memory _name, uint _age, string memory _gender) public {
        require(!users[msg.sender].isRegistered, "Already registered");
        userCounter++;


        users[msg.sender] = User({
            id: userCounter,
            user: UserType.Admin,
            name: _name,
            age: _age,
            gender: _gender,
            isRegistered: true
        });
            
    }


    function regTrainer(string memory _name, uint _age, string memory _gender) public {
        require(!users[msg.sender].isRegistered, "Already registered");
        userCounter++;
        nextTrainerId++;


        users[msg.sender] = User({
            id: userCounter,
            user: UserType.Trainer,
            name: _name,
            age: _age,
            gender: _gender,
            isRegistered: true
        });


        trainers[msg.sender] = Trainer({
            id: nextTrainerId,
            name: _name,
            age: _age,
            gender: _gender,
            isRegistered: true
        });


        trainerIds[nextTrainerId] = msg.sender;
    }


    function regParticipant(
        string memory _name,
        uint _age,
        string memory _gender,
        string memory _district,
        TrainingInterest _trainingInterest
    ) public {
        require(!users[msg.sender].isRegistered, "Already registered");
        userCounter++;
        nextParticipantId++;


        users[msg.sender] = User({
            id: userCounter,
            user: UserType.Participant,
            name: _name,
            age: _age,
            gender: _gender,
            isRegistered: true
        });


        participants[msg.sender] = Participant({
            id: nextParticipantId,
            name: _name,
            age: _age,
            gender: _gender,
            district: _district,
            trainingInterest: _trainingInterest,
            hasCompletedTraining: false,
            isRegistered: true
        });


        participantIds[nextParticipantId] = msg.sender;
    }


    // admin update
    function setAdmin(address _newAdmin) external adminOnly {
        require(_newAdmin != address(0), "New admin can't be zero address");
        admin = _newAdmin;
    }


    function updateTrainingInterest(address _participantAddr, uint8 _trainingInterestIndex) external adminOnly {
        require(participants[_participantAddr].isRegistered, "Participant not found");
        require(_trainingInterestIndex <= uint8(TrainingInterest.food_safety), "Invalid training interest");


        participants[_participantAddr].trainingInterest = TrainingInterest(_trainingInterestIndex);
        emit TrainingInterestUpdated(participants[_participantAddr].id, participants[_participantAddr].trainingInterest);
    }


    function markTrainingCompleted(address _participantAddr) external adminOnly {
        require(participants[_participantAddr].isRegistered, "Participant not found");
        require(!participants[_participantAddr].hasCompletedTraining, "Training already marked completed");


        participants[_participantAddr].hasCompletedTraining = true;
        emit TrainingMarkedCompleted(participants[_participantAddr].id);
    }


    function getTrainingInterestString(address _participantAddr) external view returns (string memory) {
        require(participants[_participantAddr].isRegistered, "Participant not found");
        TrainingInterest interest = participants[_participantAddr].trainingInterest;
        if (interest == TrainingInterest.first_aid) return "first_aid";
        if (interest == TrainingInterest.shelter_rebuild) return "shelter_rebuild";
        if (interest == TrainingInterest.food_safety) return "food_safety";
        return "UNKNOWN";
    }


    event TrainingInterestUpdated(uint256 indexed id, TrainingInterest newInterest);
    event TrainingMarkedCompleted(uint256 indexed id);


    // training slot
    struct TrainingSlot {
        bool isBooked;
        uint256 trainerId;
        uint256 participantId;
        uint256 slotNumber;
    }


    mapping(uint256 => mapping(uint256 => TrainingSlot)) public trainingSlots;
    uint256 public constant MAX_SLOTS_PER_DAY = 16;
    uint256 public bookingFee = 0.001 ether;


    event TrainingSlotBooked(uint256 indexed trainerId,uint256 indexed participantId,uint256 slotNumber);
    event BookingFeePaid(uint256 indexed participantId,uint256 amount);


    function bookTrainingSlot(uint256 _trainerId, uint256 _slotNumber) external payable participantOnly {
        require(trainers[trainerIds[_trainerId]].isRegistered, "Trainer not found");
        require(_slotNumber >= 1 && _slotNumber <= MAX_SLOTS_PER_DAY, "Invalid slot number");
        require(msg.value >= bookingFee, "Insufficient booking fee");
        require(!trainingSlots[_trainerId][_slotNumber].isBooked, "Slot already booked");


        uint256 participantId = participants[msg.sender].id;
        trainingSlots[_trainerId][_slotNumber] = TrainingSlot({
            trainerId: _trainerId,
            participantId: participantId,
            slotNumber: _slotNumber,
            isBooked: true
        });


        if (admin != address(0)) {
            payable(admin).transfer(msg.value);
        }


        emit TrainingSlotBooked(_trainerId, participantId, _slotNumber);
        emit BookingFeePaid(participantId, msg.value);
    }


    // Helper function to get time range for a slot
    function getSlotTimeRange(uint256 _slotNumber) public pure returns (string memory) {
        if (_slotNumber == 1) return "9:00 AM - 9:30 AM";
        if (_slotNumber == 2) return "9:31 AM - 10:00 AM";
        if (_slotNumber == 3) return "10:01 AM - 10:30 AM";
        if (_slotNumber == 4) return "10:31 AM - 11:00 AM";
        if (_slotNumber == 5) return "11:01 AM - 11:30 AM";
        if (_slotNumber == 6) return "11:31 AM - 12:00 PM";
        if (_slotNumber == 7) return "12:01 PM - 12:30 PM";
        if (_slotNumber == 8) return "12:31 PM - 1:00 PM";
        if (_slotNumber == 9) return "1:01 PM - 1:30 PM";
        if (_slotNumber == 10) return "1:31 PM - 2:00 PM";
        if (_slotNumber == 11) return "2:01 PM - 2:30 PM";
        if (_slotNumber == 12) return "2:31 PM - 3:00 PM";
        if (_slotNumber == 13) return "3:01 PM - 3:30 PM";
        if (_slotNumber == 14) return "3:31 PM - 4:00 PM";
        if (_slotNumber == 15) return "4:01 PM - 4:30 PM";
        if (_slotNumber == 16) return "4:31 PM - 5:00 PM";
        return "Invalid Slot";
    }

    // Get all trainers schedule with detailed information
    function getAllTrainersSchedule() external view returns (TrainerSchedule[] memory) {
        uint256 totalTrainers = nextTrainerId;
        TrainerSchedule[] memory allSchedules = new TrainerSchedule[](totalTrainers);

        for (uint256 t = 1; t <= totalTrainers; t++) {
            address trainerAddr = trainerIds[t];
            
            // Count booked slots first
            uint256 bookedCount = 0;
            for (uint256 s = 1; s <= MAX_SLOTS_PER_DAY; s++) {
                if (trainingSlots[t][s].isBooked) bookedCount++;
            }

            // Create arrays for booked slots
            uint256[] memory bookedSlots = new uint256[](bookedCount);
            string[] memory bookedSlotTimes = new string[](bookedCount);
            string[] memory participantNames = new string[](bookedCount);
            
            uint256 index = 0;
            for (uint256 s = 1; s <= MAX_SLOTS_PER_DAY; s++) {
                if (trainingSlots[t][s].isBooked) {
                    bookedSlots[index] = s;
                    bookedSlotTimes[index] = getSlotTimeRange(s);
                    
                    address participantAddr = participantIds[trainingSlots[t][s].participantId];
                    participantNames[index] = participants[participantAddr].name;
                    index++;
                }
            }
            
            allSchedules[t - 1] = TrainerSchedule({
                trainerId: t,
                trainerName: trainers[trainerAddr].name,
                bookedSlots: bookedSlots,
                bookedSlotTimes: bookedSlotTimes,
                participantNames: participantNames
            });
        }

        return allSchedules;
    }

    // Get all available slots with detailed information
    function getAllAvailableSlots() external view returns (TrainerAvailability[] memory) {
        uint256 totalTrainers = nextTrainerId;
        TrainerAvailability[] memory allAvailable = new TrainerAvailability[](totalTrainers);

        for (uint256 t = 1; t <= totalTrainers; t++) {
            address trainerAddr = trainerIds[t];
            
            // Count available slots first
            uint256 availableCount = 0;
            for (uint256 s = 1; s <= MAX_SLOTS_PER_DAY; s++) {
                if (!trainingSlots[t][s].isBooked) availableCount++;
            }

            // Create arrays for available slots
            uint256[] memory availableSlots = new uint256[](availableCount);
            string[] memory availableSlotTimes = new string[](availableCount);
            
            uint256 index = 0;
            for (uint256 s = 1; s <= MAX_SLOTS_PER_DAY; s++) {
                if (!trainingSlots[t][s].isBooked) {
                    availableSlots[index] = s;
                    availableSlotTimes[index] = getSlotTimeRange(s);
                    index++;
                }
            }
            
            allAvailable[t - 1] = TrainerAvailability({
                trainerId: t,
                trainerName: trainers[trainerAddr].name,
                availableSlots: availableSlots,
                availableSlotTimes: availableSlotTimes
            });
        }

        return allAvailable;
    }

    function checkTrainingSlot(uint256 _trainerId, uint256 _slotNumber) external view returns (bool, uint256, string memory) {
        require(trainers[trainerIds[_trainerId]].isRegistered, "Trainer not found");
        require(_slotNumber >= 1 && _slotNumber <= MAX_SLOTS_PER_DAY, "Invalid slot number");

        TrainingSlot memory slot = trainingSlots[_trainerId][_slotNumber];

        if (slot.isBooked) {
            address participantAddr = participantIds[slot.participantId];
            string memory name = participantAddr != address(0) ? participants[participantAddr].name : "";
            return (true, slot.participantId, name);
        } else {
            return (false, 0, "");
        }
    }
}

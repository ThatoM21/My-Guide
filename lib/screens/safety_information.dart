import 'package:flutter/material.dart';

class EmergencyTransportScreen extends StatelessWidget {
  const EmergencyTransportScreen({super.key}); 

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 60, 22, 107), // Dark background
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text(
          "Info & Services",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      // SingleChildScrollView allows the whole page to scroll if the screen is small
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            
            // EMERGENCY NUMBERS SECTION
            
            const Text(
              "Emergency Numbers",
              style: TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 15),

            _buildInfoCard(
              icon: Icons.local_police,
              iconColor: Colors.blueAccent,
              title: "Police (Pretoria Central)",
              details: "10111",
            ),
            
            _buildInfoCard(
              icon: Icons.local_fire_department,
              iconColor: Colors.redAccent,
              title: "Fire Station",
              details: "10177\n012 310 6300",
            ),

            _buildInfoCard(
              icon: Icons.local_hospital,
              iconColor: Colors.greenAccent,
              title: "Hospitals Around Pretoria Central",
              details: "Steve Biko Academic Hospital: 012 354 1000\n\nNetcare Pretoria East Hospital: 012 422 2300\n\nMediclinic Muelmed: 086 111 4422",
            ),

            const SizedBox(height: 30),

        
            const Text(
              "Modes of Transportation",
              style: TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 15),

            _buildInfoCard(
              icon: Icons.directions_car,
              iconColor: Colors.white,
              title: "Uber",
              details: "Available 24/7 across Pretoria. Download the app or visit uber.com to book a ride.",
            ),

            _buildInfoCard(
              icon: Icons.electric_car,
              iconColor: Colors.greenAccent,
              title: "Bolt",
              details: "Affordable ride-hailing service. Download the Bolt app to request a driver.",
            ),

            _buildInfoCard(
              icon: Icons.train,
              iconColor: Colors.orangeAccent,
              title: "Gautrain Station",
              details: "The closest station to Pretoria Central is Hatfield or Pretoria Station. Connects to Johannesburg, OR Tambo Airport, and Sandton.",
            ),

            _buildInfoCard(
              icon: Icons.directions_bus,
              iconColor: Colors.yellowAccent,
              title: "City Buses (A Re Yeng)",
              details: "The city's rapid transit bus system. Main stations are located at Pretoria Station and Hatfield.",
            ),

          ],
        ),
      ),
    );
  }

  // A reusable widget that creates the static information box
  Widget _buildInfoCard({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String details,
  }) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 15),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF12072A), // Dark panel color
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white12, width: 1), // Subtle border
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Icon on the left
          Icon(icon, color: iconColor, size: 32),
          const SizedBox(width: 15),
          
          // Text on the right
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  details,
                  style: const TextStyle(
                    color: Colors.white70, // Slightly dimmed text for readability
                    fontSize: 14,
                    height: 1.4, // Adds a little spacing between lines
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
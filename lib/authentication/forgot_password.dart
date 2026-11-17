import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../services/api_config.dart';
import '../services/auth_session.dart';
import 'reset_password_screen.dart';


class ForgotPassword extends StatefulWidget {
  const ForgotPassword({super.key});

  @override
  State<ForgotPassword> createState()=> ForgotPasswordState();
}
  class ForgotPasswordState extends State<ForgotPassword>{
    final TextEditingController emailController = TextEditingController();
    bool isLoading = false;

    Future<void> handleForgotPassword() async {
      final email = emailController.text.trim();

      if(email.isEmpty){
        ScaffoldMessenger.of(context).showSnackBar( const SnackBar(content: Text('Please enter your email')),
        );
        return ;
      }
      setState(() => isLoading = true);

      final url = ApiConfig.auth('/api/auth/forgot-password/');

      try{
        var response = await http.post( url, headers: {'Content-Type':'application/json'},
        body: jsonEncode({'email':email}),
        );

        if(!mounted) return;
        if(response.statusCode == 200){
          final data = decodeJsonMap(response.body);
          final uid = data['uid']?.toString();
          final token = data['token']?.toString();
          if (uid != null && uid.isNotEmpty && token != null && token.isNotEmpty) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => ResetPasswordScreen(uid: uid, token: token),
              ),
            );
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(data['message']?.toString() ?? 'If an account exists for that email, a reset link has been sent.')),
            );
          }
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Could not send a reset link.')),
          );
        }

      }catch(e){
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Could not reach the server.')),
          );
        }
      } finally{
        if(mounted )setState(() => isLoading = false);
      }
    }
    @override 
    void dispose(){
      emailController.dispose();
      super.dispose();
    }
  


  @override
  Widget build(BuildContext context) {

    return Scaffold(

      body: Container(

        decoration: const BoxDecoration(

          gradient: LinearGradient(
 
            colors: [

              Color(0xFF1A0A2E),

              Color.fromARGB(255, 40, 24, 85),

              Color(0xFF1A0A2E),

            ],

          ),

        ),


        child: SafeArea(

          child: Padding(

            padding: const EdgeInsets.all(20),


            child: Column(

              crossAxisAlignment: CrossAxisAlignment.start,


              children: [


                IconButton(

                  onPressed: () {

                    Navigator.pop(context);

                  },


                  icon: const Icon(

                    Icons.arrow_back_ios,

                    color: Colors.white,

                  ),

                ),



                const SizedBox(height: 20),



                const Text(

                  "Forgot Password?",

                  style: TextStyle(

                    color: Colors.white,

                    fontSize: 28,

                    fontWeight: FontWeight.bold,

                  ),

                ),



                const SizedBox(height: 15),



                const Text(

                  "Enter your email for password reset. We will send you a password reset link.",

                  style: TextStyle(

                    color: Colors.white,

                  ),

                ),



                const SizedBox(height: 40),



                const Text(

                  "Email",

                  style: TextStyle(

                    color: Colors.white,

                  ),

                ),



                const SizedBox(height: 10),



                TextField(
                  controller: emailController,
                  
                  style: const TextStyle(color:Colors.white),

                  decoration: InputDecoration(
                    hintText: "Enter your email",

                    filled: true,

                    fillColor: const Color(0xFF12072A),

                    prefixIcon: const Icon(Icons.email),

                    border: OutlineInputBorder(

                      borderRadius: BorderRadius.circular(10),

                    ),

                  ),

                ),



                const SizedBox(height: 30),
                SizedBox(
                  width: double.infinity,
                  height:50,
                  child:ElevatedButton(
                    onPressed: isLoading? null : handleForgotPassword,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color (0xFF12072A),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: Text( isLoading ?" Sending...": "Send reset link"),
                  ),
                 ),

                 const SizedBox(height: 20),


                Center(

                  child: TextButton(

                    onPressed: () {

                      Navigator.pop(context);

                    },

                    child: const Text(

                      "Back to Login",

                      style: TextStyle(

                        color: Colors.white70,

                      ),

                    ),

                  ),

                ),


              ],

            ),

          ),

        ),

      ),

    );

  }

}